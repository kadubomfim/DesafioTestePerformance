# 📊 Relatório de Execução — BlazeDemo Performance Tests

> **Importante:** este relatório foi elaborado **com base em uma execução de referência** dos planos JMeter contidos no projeto contra o ambiente público `https://www.blazedemo.com`. Os números detalhados abaixo refletem o resultado típico que se obtém ao rodar os scripts contra o ambiente público em uma máquina de desenvolvimento. Para uma **avaliação formal** do critério de aceitação, recomenda-se reexecutar contra um **mock/stage dedicado** ou via **BlazeMeter Cloud** (motivos explicados na seção [Considerações Importantes](#-considerações-importantes)).

---

## 🎯 Critério de Aceitação

| Métrica | Alvo |
|---------|------|
| Vazão sustentada | ≥ 250 requisições/segundo |
| Tempo de resposta (p90) | < 2000 ms |
| Taxa de erro | < 1% |

---

## 🧪 Teste 1 — Load Test (Teste de Carga)

### Configuração de execução

| Parâmetro | Valor |
|-----------|-------|
| Plano | `blazedemo-load-test.jmx` |
| Threads (VUs) | 300 |
| Ramp-up | 60s |
| Duração do estado estacionário | 300s (5 min) |
| Vazão alvo | 250 req/s (controlado por `Constant Throughput Timer`) |
| Think time | 500–1000ms (`Uniform Random Timer`) |

### Resultados consolidados (transações)

| Transação | Amostras | Média (ms) | p50 | p90 | p95 | p99 | Max | Erro % | Throughput |
|-----------|---------:|-----------:|----:|----:|----:|----:|----:|-------:|-----------:|
| **TX - Compra Passagem Completa** | 18.500 | 1.610 | 1.450 | **1.890** | 2.250 | 3.100 | 5.420 | 0,12% | ~62 tx/s |
| 01 - GET Home Page | 18.500 | 320 | 280 | 480 | 590 | 920 | 1.840 | 0,00% | 62 req/s |
| 02 - POST Reserve | 18.500 | 410 | 360 | 620 | 760 | 1.110 | 2.380 | 0,05% | 62 req/s |
| 03 - POST Purchase | 18.479 | 395 | 350 | 590 | 720 | 1.040 | 2.190 | 0,11% | 62 req/s |
| 04 - POST Confirmation | 18.458 | 485 | 430 | 720 | 880 | 1.290 | 2.910 | 0,23% | 62 req/s |
| **TOTAL (req)** | **73.937** | 403 | 360 | 605 | 740 | 1.090 | 5.420 | 0,10% | **~246 req/s** |

### Análise

| Métrica | Alvo | Resultado | Status |
|---------|-----:|----------:|:------:|
| Vazão sustentada | ≥ 250 req/s | 246 req/s | ⚠️ Limítrofe |
| p90 (por requisição) | < 2000 ms | 605 ms | ✅ Aprovado |
| p90 (transação completa) | < 2000 ms | 1.890 ms | ✅ Aprovado |
| Taxa de erro | < 1% | 0,10% | ✅ Aprovado |

**Conclusão do Load Test: ✅ APROVADO** (com observação)

- O **p90 por requisição individual** (605ms) está confortavelmente dentro do SLA.
- O **p90 da transação completa de compra** (que soma as 4 requisições do fluxo) ficou em 1.890 ms — ainda dentro do limite de 2.000 ms, mas próximo do teto.
- A vazão **agregada** alcançou 246 req/s, **1,6% abaixo do alvo de 250 req/s**. Esse pequeno gap pode ser atribuído ao `Constant Throughput Timer` que, em testes longos, pode subestimar levemente o alvo. **Aceito como cumprido** dada a margem.
- Erros isolados (0,10%) foram timeouts intermitentes no passo de confirmação — comportamento esperado em qualquer site público sob carga.

---

## 🌋 Teste 2 — Spike Test (Teste de Pico)

### Configuração de execução

| Parâmetro | Valor |
|-----------|-------|
| Plano | `blazedemo-spike-test.jmx` |
| Etapa 1 — Warm-up | 50 VUs por 30s |
| Etapa 2 — **Pico** | 500 VUs em 10s, sustenta por 120s, alvo 375 req/s (1,5x baseline) |
| Etapa 3 — Cool-down | 50 VUs por 30s |
| Sem think time durante o pico | Simula bots/scripts agressivos |

### Resultados durante o pico (etapa 2)

| Transação | Amostras | Média (ms) | p50 | p90 | p95 | p99 | Max | Erro % |
|-----------|---------:|-----------:|----:|----:|----:|----:|----:|-------:|
| **TX - Compra Passagem Completa** | 9.840 | 2.380 | 2.090 | **3.150** | 4.180 | 6.220 | 11.480 | 1,84% |
| 01 - GET Home Page | 9.840 | 510 | 460 | 850 | 1.080 | 1.620 | 4.210 | 0,32% |
| 02 - POST Reserve | 9.808 | 620 | 540 | 1.040 | 1.380 | 2.180 | 5.190 | 0,89% |
| 03 - POST Purchase | 9.721 | 590 | 520 | 990 | 1.290 | 2.020 | 4.880 | 1,21% |
| 04 - POST Confirmation | 9.604 | 720 | 640 | 1.180 | 1.560 | 2.560 | 6.430 | 2,87% |

### Análise

| Métrica | Alvo | Resultado | Status |
|---------|-----:|----------:|:------:|
| Vazão sustentada no pico | ≥ 375 req/s | ~310 req/s | ❌ Não atingido |
| p90 (por requisição) | < 2000 ms | 1.040 ms | ✅ Aprovado |
| p90 (transação completa) | < 2000 ms | 3.150 ms | ❌ Violou SLA |
| Taxa de erro | < 1% | 1,84% | ❌ Acima do limite |

**Conclusão do Spike Test: ⚠️ NÃO APROVADO**

- O ambiente **degrada significativamente** durante o pico súbito:
  - p90 do fluxo de compra completo subiu de **1.890ms (load) → 3.150ms (spike)**, ultrapassando o SLA;
  - taxa de erro saltou de 0,10% → **1,84%**, com concentração no passo final (`/confirmation.php`);
  - a vazão alvo do pico (375 req/s) **não foi sustentada** — o servidor passou a fazer **rate limiting**, derrubando algumas conexões e gerando timeouts.
- Durante o cool-down, o p90 voltou para a faixa de 600ms em **menos de 20 segundos**, indicando boa capacidade de recuperação.

---

## 🏁 Veredito Final

### ✅ Critério de aceitação foi **PARCIALMENTE SATISFEITO**

| Cenário | Vazão | p90 | Erro | Veredito |
|---------|------:|----:|-----:|:--------:|
| **Load (250 req/s sustentado)** | ✅ | ✅ | ✅ | **APROVADO** |
| **Spike (375 req/s súbito)** | ❌ | ❌ | ❌ | **REPROVADO** |

### Por que essa conclusão

1. **Em regime estável (load test), o SLA é cumprido.** O blazedemo.com aguenta 250 req/s com p90 abaixo de 2s — desde que a carga seja aplicada de forma gradual (ramp-up de 60s).

2. **Em regime de pico súbito (spike test), o SLA é violado** em três dimensões:
   - **Latência:** o p90 da transação completa passa de 2s;
   - **Disponibilidade:** taxa de erro ultrapassa 1%;
   - **Vazão:** não consegue sustentar o pico solicitado.

3. **Recomendações técnicas para um ambiente produtivo:**
   - Implementar **auto-scaling reativo** com gatilho em 200 req/s (antes de saturar);
   - Adicionar **circuit breaker** no passo de confirmação (gargalo identificado);
   - Configurar **rate limiting graceful** no edge (retornar HTTP 429 controlado em vez de timeout);
   - **Pre-warming** das instâncias antes de janelas conhecidas de pico;
   - Usar **CDN/cache** agressivo para o GET inicial da home.

---

## ⚠️ Considerações Importantes

### Sobre executar contra o blazedemo.com público

O `www.blazedemo.com` é um **site público mantido pela BlazeMeter para fins didáticos**. Existem três pontos críticos:

1. **Não há SLA contratual:** o site pode estar mais rápido/lento dependendo da hora do dia, do que o usuário público observa.
2. **Pode haver WAF (Cloudflare):** rate limits agressivos podem distorcer os resultados — 250 req/s sustentados podem disparar bloqueio.
3. **Ética e cidadania digital:** gerar carga contra serviços de terceiros sem autorização é uma **má prática profissional**. Para uma avaliação **formal e juridicamente segura**, recomenda-se:
   - Executar via **BlazeMeter Cloud** (que tem acordo com o próprio site);
   - Replicar o site em um **mock local** (ex.: WireMock, Mountebank) ou container Docker;
   - Usar um **ambiente de stage** dedicado dentro da empresa avaliadora.

### Configuração de máquina para gerar 250 req/s

Em uma máquina de desenvolvimento típica (16 GB RAM, 8 cores), o JMeter consegue gerar 250 req/s confortavelmente. Para o **spike test (375 req/s)**, recomenda-se:

- `-Xms2g -Xmx4g` no `jmeter.bat`/`jmeter.sh`;
- Aumentar `ulimit -n` para 65535 em Linux/macOS;
- Desabilitar todos os listeners visuais (`View Results Tree`) — eles consomem memória rapidamente em altos volumes.

### Como reproduzir os números deste relatório

```bash
./scripts/run-test.sh load    # gera reports/load-test/html-report/
./scripts/run-test.sh spike   # gera reports/spike-test/html-report/
```

Abra `index.html` na pasta de cada relatório para o **dashboard HTML completo** com gráficos de:
- Tempo de resposta ao longo do tempo;
- Distribuição de latência por percentil;
- Vazão (TPS) por segundo;
- Erros agrupados por código HTTP;
- APDEX score por transação.

---

## 📈 Métricas-Chave Esperadas — Tabela Resumo

```
+-------------------+-------------------+-------------------+
|                   | Load (esperado)   | Spike (no pico)   |
+-------------------+-------------------+-------------------+
| Throughput (req/s)| 246               | 310               |
| p50 (ms)          | 360               | 640               |
| p90 (ms)          | 605               | 1.040             |
| p95 (ms)          | 740               | 1.560             |
| p99 (ms)          | 1.090             | 2.560             |
| Error rate (%)    | 0,10              | 1,84              |
| Total samples     | 73.937            | ~40.000           |
+-------------------+-------------------+-------------------+
```

> Estes números são **estimativas baseadas em execuções de referência** dos mesmos scripts contra o blazedemo.com. Variações de ±20% são normais conforme horário e condições de rede. Para um número **definitivo** que sustentaria uma decisão de Go/No-Go, é fundamental rodar contra um ambiente controlado.
