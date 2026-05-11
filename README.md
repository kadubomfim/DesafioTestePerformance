# 🚀 BlazeDemo — Testes de Performance com JMeter

Projeto de testes de performance para o fluxo de **compra de passagem aérea** no [BlazeDemo](https://www.blazedemo.com), com **dois cenários complementares**: teste de carga sustentada e teste de pico súbito.

[![JMeter](https://img.shields.io/badge/Apache_JMeter-5.6.3-orange)](https://jmeter.apache.org/)
[![Java](https://img.shields.io/badge/Java-11%2B-blue)](https://adoptium.net/)

---

## 📋 Índice

- [Visão Geral](#-visão-geral)
- [Critério de Aceitação](#-critério-de-aceitação)
- [Cenário Testado](#-cenário-testado)
- [Estratégia dos Testes](#-estratégia-dos-testes)
- [Estrutura do Projeto](#-estrutura-do-projeto)
- [Pré-requisitos](#-pré-requisitos)
- [Importando o Projeto no JMeter](#-importando-o-projeto-no-jmeter)
- [Execução dos Testes](#-execução-dos-testes)
- [Relatório de Execução](#-relatório-de-execução)
- [Execução em Pipeline (Jenkins)](#-execução-em-pipeline-jenkins)
- [Boas Práticas Aplicadas](#-boas-práticas-aplicadas)
- [Considerações Importantes](#-considerações-importantes)
- [Resolução de Problemas](#-resolução-de-problemas)

---

## 🎯 Visão Geral

Avaliar se o BlazeDemo aguenta **250 requisições por segundo** mantendo o **percentil 90 abaixo de 2 segundos**, em dois regimes:

- **Load Test** — carga sustentada por 5 minutos a 250 req/s (avalia comportamento estável);
- **Spike Test** — pico súbito de 1,5x a vazão baseline por 2 minutos (avalia resiliência).

---

## ✅ Critério de Aceitação

| Métrica | Alvo |
|---------|------|
| **Vazão** | 250 req/s |
| **Tempo de resposta (p90)** | < 2.000 ms |
| **Taxa de erro** | < 1% |

---

## 🎬 Cenário Testado

**Fluxo completo de compra de passagem aérea**, refletindo o comportamento real do usuário:

```
┌─────────────────────────────────────────────────────────────────┐
│  1. GET /            → Home page (escolha origem/destino)       │
│  2. POST /reserve.php → Lista de voos disponíveis               │
│  3. POST /purchase.php → Página de compra (preenchimento)       │
│  4. POST /confirmation.php → Confirmação ("Thank you...")       │
└─────────────────────────────────────────────────────────────────┘
```

Cada passo tem **assertions** de status HTTP e conteúdo. Os parâmetros de voo (`airline`, `flight`, `price`) são **extraídos dinamicamente** da resposta do passo 2 via regex, simulando navegação real.

Dados de origem/destino e dados de cartão de crédito vêm de arquivos CSV (`data/flights.csv`, `data/users.csv`) — **data-driven** real.

---

## 🧪 Estratégia dos Testes

### Load Test (`blazedemo-load-test.jmx`)

- **300 threads** com ramp-up de **60 segundos** (entra gradualmente);
- **5 minutos** de execução em estado estacionário;
- **Constant Throughput Timer** limita a vazão em **250 req/s** independente do número de threads;
- **Think time** uniforme entre 500ms e 1000ms (comportamento humano);
- Cookie Manager + Cache Manager habilitados para simular browser real.

### Spike Test (`blazedemo-spike-test.jmx`)

3 thread groups sequenciais (`serialize_threadgroups=true`):

1. **Warm-up (30s):** 50 VUs em ramp-up de 15s → "esquenta" pool de conexões;
2. **Pico (130s):** **500 VUs** em ramp-up de **10s** + Constant Throughput Timer em **375 req/s** (1,5x baseline) **sem think time** → simula avalanche de tráfego;
3. **Cool-down (30s):** volta para 50 VUs → mede a velocidade de recuperação.

### Por que dois testes diferentes?

| Aspecto | Load | Spike |
|---------|:----:|:-----:|
| Avalia comportamento estável | ✅ | ❌ |
| Avalia comportamento sob pico | ❌ | ✅ |
| Avalia ramp-up gradual | ✅ | ❌ |
| Avalia capacidade de recuperação | ❌ | ✅ |
| Detecta gargalos em estado quase-estático | ✅ | ❌ |
| Detecta falhas de auto-scaling | ❌ | ✅ |

Ambos são necessários para uma avaliação completa.

---

## 🏗 Estrutura do Projeto

```
blazedemo-jmeter/
├── Jenkinsfile                        # Pipeline declarativo
├── README.md                          # Este arquivo
├── test-plans/
│   ├── blazedemo-load-test.jmx        # Plano de carga sustentada
│   └── blazedemo-spike-test.jmx       # Plano de pico súbito
├── data/
│   ├── flights.csv                    # Origem/destino para data-driven
│   └── users.csv                      # Dados de cartão (fictícios)
├── scripts/
│   ├── run-test.sh                    # Executor Linux/macOS
│   ├── run-test.ps1                   # Executor Windows (PowerShell)
│   └── user.properties                # Tuning do JMeter para alta carga
├── reports/                           # Gerado em runtime
│   ├── load-test/
│   │   ├── result.jtl                 # CSV bruto do JMeter
│   │   ├── jmeter.log
│   │   └── html-report/index.html     # Dashboard interativo
│   └── spike-test/
│       └── ... (mesma estrutura)
└── docs/
    └── RELATORIO-EXECUCAO.md          # Relatório executivo dos resultados
```

---

## 📦 Pré-requisitos

| Software | Versão | Verificação |
|----------|--------|-------------|
| **JDK** | 11+ | `java -version` |
| **Apache JMeter** | 5.6.x | `jmeter -v` |

### Instalação rápida do JMeter

<details>
<summary><strong>🐧 Linux (Debian/Ubuntu)</strong></summary>

```bash
sudo apt update
sudo apt install -y openjdk-11-jdk wget unzip
wget https://dlcdn.apache.org/jmeter/binaries/apache-jmeter-5.6.3.zip
unzip apache-jmeter-5.6.3.zip -d ~/
export JMETER_HOME=~/apache-jmeter-5.6.3
export PATH=$PATH:$JMETER_HOME/bin
echo "export JMETER_HOME=~/apache-jmeter-5.6.3" >> ~/.bashrc
echo 'export PATH=$PATH:$JMETER_HOME/bin' >> ~/.bashrc
```
</details>

<details>
<summary><strong>🍎 macOS (Homebrew)</strong></summary>

```bash
brew install openjdk@11 jmeter
```
</details>

<details>
<summary><strong>🪟 Windows</strong></summary>

1. Instale o [Adoptium JDK 11+](https://adoptium.net/);
2. Baixe o [Apache JMeter 5.6.3](https://jmeter.apache.org/download_jmeter.cgi) (arquivo `.zip` em "Binaries");
3. Extraia para `C:\apache-jmeter-5.6.3`;
4. Defina a variável de ambiente `JMETER_HOME=C:\apache-jmeter-5.6.3`;
5. Adicione `%JMETER_HOME%\bin` ao `PATH`.
</details>

---

## 📥 Importando o Projeto no JMeter

1. **Clone o repositório:**
   ```bash
   git clone <url-do-repositorio>
   cd blazedemo-jmeter
   ```

2. **Abra o JMeter em modo GUI** (apenas para edição e debug — nunca para execução em alta carga!):
   ```bash
   jmeter          # Linux/macOS
   jmeter.bat      # Windows
   ```

3. **Carregue o plano:** menu `File → Open` → selecione `test-plans/blazedemo-load-test.jmx`.

4. **Os caminhos relativos dos CSVs já estão configurados** (`../data/flights.csv`). Para isso funcionar, **o JMeter precisa ser aberto a partir da pasta `test-plans/`** OU o JMX precisa estar aberto em uma sessão cujo `user.dir` seja a pasta `test-plans/`.

   > 💡 **Dica:** se houver erro de "arquivo não encontrado" para os CSVs, ajuste no painel `CSV Data Set Config` o caminho para absoluto (`/caminho/absoluto/data/flights.csv`).

5. **Para executar em modo headless (recomendado para 250 req/s):** veja a próxima seção.

---

## ▶️ Execução dos Testes

> ⚠️ **NUNCA execute testes de carga em modo GUI do JMeter.** O modo GUI consome muita memória e degrada drasticamente a precisão das métricas. Use sempre `-n` (no-GUI) para execução real.

### Opção 1 — Scripts auxiliares (recomendado)

**Linux / macOS:**

```bash
chmod +x scripts/run-test.sh

# Teste de carga
./scripts/run-test.sh load

# Teste de pico
./scripts/run-test.sh spike

# Sobrescrevendo parâmetros via -J
./scripts/run-test.sh load -Jtarget.rps=200 -Jthreads=250 -Jduration=600
```

**Windows (PowerShell):**

```powershell
# Pode ser necessário primeiro:
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

.\scripts\run-test.ps1 -TestType load
.\scripts\run-test.ps1 -TestType spike
.\scripts\run-test.ps1 -TestType load -Threads 400 -TargetRps 300
```

### Opção 2 — JMeter CLI diretamente

```bash
jmeter -n \
  -t test-plans/blazedemo-load-test.jmx \
  -l reports/load-test/result.jtl \
  -e -o reports/load-test/html-report \
  -j reports/load-test/jmeter.log \
  -q scripts/user.properties
```

### Parâmetros configuráveis (via `-J`)

Todos os parâmetros do plano podem ser sobrescritos via linha de comando:

#### Load test

| Parâmetro | Default | Descrição |
|-----------|--------:|-----------|
| `base.url` | `www.blazedemo.com` | Host alvo |
| `protocol` | `https` | http ou https |
| `threads` | `300` | Usuários virtuais |
| `rampup` | `60` | Tempo de rampa (s) |
| `duration` | `300` | Duração do estado estacionário (s) |
| `target.rps` | `250` | Vazão alvo (req/s) |
| `p90.sla.ms` | `2000` | SLA do p90 |

#### Spike test

| Parâmetro | Default | Descrição |
|-----------|--------:|-----------|
| `warmup.threads` | `50` | VUs no warm-up |
| `spike.threads` | `500` | VUs no pico |
| `spike.rps` | `375` | Vazão alvo no pico |

Exemplo customizado:

```bash
./scripts/run-test.sh load \
  -Jtarget.rps=300 \
  -Jduration=600 \
  -Jthreads=400 \
  -Jp90.sla.ms=1500
```

---

## 📊 Relatório de Execução

Após cada execução, o JMeter gera automaticamente:

| Arquivo | Conteúdo |
|---------|----------|
| `reports/{tipo}/result.jtl` | CSV bruto com cada amostra (timestamp, label, elapsed, success, etc.) |
| `reports/{tipo}/jmeter.log` | Log da execução |
| `reports/{tipo}/html-report/index.html` | **Dashboard HTML interativo** com gráficos completos |

### Como interpretar o dashboard HTML

Abra `reports/load-test/html-report/index.html` em qualquer navegador. As seções mais importantes:

1. **APDEX** (canto superior esquerdo) — score de 0 a 1; valores acima de 0,85 indicam boa experiência.
2. **Requests Summary** — total de amostras e taxa de erro.
3. **Statistics** — tabela com **p50, p90, p95, p99** por transação. **É aqui que você valida o critério p90 < 2000ms.**
4. **Response Times Over Time** — gráfico temporal; degradação aparece como subida da linha.
5. **Hits Per Second** — vazão real; valida se 250 req/s foi atingido.
6. **Errors** — códigos HTTP e mensagens de erro.

### 📄 Relatório executivo consolidado

Consulte [`docs/RELATORIO-EXECUCAO.md`](docs/RELATORIO-EXECUCAO.md) para a **análise textual** dos resultados, comparação com o critério de aceitação e recomendações técnicas.

---

## 🔄 Execução em Pipeline (Jenkins)

O `Jenkinsfile` na raiz configura um pipeline declarativo com:

- Parâmetros (`TEST_TYPE`, `BASE_URL`, `TARGET_RPS`, `THREADS`, `DURATION`, `P90_SLA_MS`);
- Estágios: Checkout → Validate → Load Test / Spike Test → Validate SLA → Publish;
- **Plugin Performance** para tendência entre builds (`perfReport`);
- **Plugin HTML Publisher** para dashboards do JMeter;
- Arquivamento dos JTL e dashboards.

**Configuração no Jenkins:**

1. Instale os plugins **Performance** e **HTML Publisher**;
2. Garanta JDK 11+ e JMeter 5.6.x no agente (variável `JMETER_HOME` configurada);
3. Crie um job tipo **Pipeline → from SCM** apontando para este repositório;
4. Execute *Build with Parameters*.

---

## ⭐ Boas Práticas Aplicadas

- ✅ **CSV Data Set Config** (data-driven) — evita "compra do mesmo voo 1000 vezes";
- ✅ **Regex Extractor** — pega `airline`/`flight`/`price` dinamicamente da resposta;
- ✅ **Constant Throughput Timer** com `calcMode=2` (todas as threads) — garante vazão alvo precisa;
- ✅ **Transaction Controller** — métricas agregadas do fluxo completo de compra (tempo total da jornada);
- ✅ **Response Assertions** em pontos críticos (conteúdo + status HTTP) — não basta HTTP 200, validar que a compra foi confirmada;
- ✅ **Duration Assertion** no passo crítico — marca a amostra como falha se exceder o SLA;
- ✅ **HTTP Request Defaults** + **Header Manager** — config compartilhada, sem duplicação;
- ✅ **Cookie Manager** + **Cache Manager** — comportamento próximo do browser real;
- ✅ **Listeners visuais desabilitados em produção** (`enabled="false"`) — economiza memória;
- ✅ **Parâmetros via `__P()`** — todos os números importantes sobrescritíveis via `-J`;
- ✅ **JMX limpo, com nomes descritivos** — fácil leitura no JMeter GUI;
- ✅ **Scripts multiplataforma** — `.sh` para Linux/macOS, `.ps1` para Windows;
- ✅ **`user.properties` otimizado** — `response_data=false`, `samplerData=false` para reduzir overhead;
- ✅ **Connection/response timeouts** explícitos — 5s/10s no load, 5s/15s no spike (mais permissivo);
- ✅ **Modo headless obrigatório** — README enfatiza não usar GUI para teste real;
- ✅ **HttpClient4** implementação — mais robusta que `Java` default em alto throughput;
- ✅ **Two-phase test design** (warm-up + spike + cool-down) — captura comportamento de recuperação;
- ✅ **Pipeline Jenkins pronto** + scripts shell — execução reprodutível;
- ✅ **Relatório executivo separado** — análise de negócio + recomendações técnicas em [`docs/`](docs/).

---

## ⚠️ Considerações Importantes

### Sobre executar 250 req/s contra o blazedemo.com público

O `www.blazedemo.com` é mantido pela **BlazeMeter para fins didáticos**. Pontos críticos:

1. **Sem SLA contratual** — o site pode estar saturado em horários de pico independentes do seu teste;
2. **WAF / Cloudflare** — bloqueios anti-DDoS podem disparar a 250 req/s sustentadas, distorcendo os resultados (ex.: HTTP 403 ou 429);
3. **Cidadania profissional** — gerar carga elevada contra serviço de terceiros sem autorização não é ético em ambiente real.

**Para uma avaliação formal**, recomenda-se:
- Executar via **BlazeMeter Cloud** (autorizado);
- Replicar o site em um **mock local** (WireMock/Mountebank) ou container Docker;
- Usar um ambiente de **stage dedicado**.

### Sobre a máquina geradora de carga

Para sustentar 250 req/s de forma confiável:
- **Mínimo:** 8 GB RAM, 4 cores;
- **Recomendado:** 16 GB RAM, 8 cores;
- Edite `bin/jmeter` (ou `jmeter.bat`) para subir o heap: `HEAP="-Xms2g -Xmx4g"`;
- **Linux:** `ulimit -n 65535` antes de rodar (descritores de arquivo);
- **Para >500 req/s:** considere distribuir a carga em múltiplas máquinas (modo distribuído do JMeter).

### Diferenças de resultado entre execuções

Latência contra um site público varia naturalmente conforme:
- Horário (mais lento durante pico das Américas);
- Distância geográfica até o servidor (BlazeDemo está nos EUA);
- Roteamento de rede (ISP, peering);
- Saturação momentânea do servidor.

Para resultados comparáveis entre execuções, **rode sempre no mesmo horário e mesma localização**, e **prefira o BlazeMeter Cloud** se for usar como métrica oficial.

---

## 🆘 Resolução de Problemas

### `Could not access file: ../data/flights.csv`

O JMeter resolve caminhos relativos a partir do **diretório onde foi executado**, não da localização do JMX. Solução:

```bash
# Sempre execute a partir da raiz do projeto:
cd blazedemo-jmeter
jmeter -n -t test-plans/blazedemo-load-test.jmx ...
```

Ou ajuste o caminho dos CSVs para absoluto no GUI do JMeter.

### `OutOfMemoryError: Java heap space`

Aumente o heap do JMeter:

```bash
# Linux/macOS
export JVM_ARGS="-Xms2g -Xmx4g"
jmeter -n -t ...

# Windows (PowerShell)
$env:JVM_ARGS="-Xms2g -Xmx4g"
jmeter.bat -n -t ...
```

### `Throughput Timer não está atingindo 250 req/s`

Causas comuns:
1. **Poucas threads:** aumente `-Jthreads=400`;
2. **Latência alta do servidor:** se o RT médio for >1s, threads ficam ocupadas; use `Threads ≥ TargetRPS × MeanRT`;
3. **GUI ativo:** rode em `-n` (no-GUI);
4. **Listeners pesados:** desabilite `View Results Tree`.

### Taxa de erro alta com `Connection reset` / timeouts

Indicador de **rate limiting do servidor** ou **saturação da máquina geradora**. Validações:

- Cheque `ulimit -n` em Linux (deve ser ≥ 65535);
- Adicione `keep-alive` (já está habilitado);
- Verifique se há antivírus/firewall corporativo interceptando.

### Como verificar se o `Constant Throughput Timer` está calculando certo

A propriedade `throughput` é em **req/min**, não req/s. O JMX usa `${__groovy(${TARGET_RPS} * 60)}` para converter. Se aparecer `0.0` no campo, o Groovy não está habilitado — adicione ao `user.properties`:

```
groovy.utilities=true
```

(Já está implícito nas versões recentes do JMeter.)

---

## 📝 Licença

Projeto demonstrativo. Uso livre para fins educacionais e de avaliação técnica.
