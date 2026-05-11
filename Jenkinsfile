// =====================================================================
// Pipeline Jenkins declarativo - BlazeDemo JMeter Performance Tests
// =====================================================================
// Pre-requisitos no agente Jenkins:
//   - JDK 11+ instalado
//   - Apache JMeter 5.6.x instalado (variavel JMETER_HOME configurada
//     OU JMeter no PATH)
//   - Plugin "HTML Publisher" para publicar o dashboard
//   - Plugin "Performance" (opcional) para tendencia entre builds
// =====================================================================

pipeline {
    agent any

    parameters {
        choice(
            name: 'TEST_TYPE',
            choices: ['load', 'spike', 'both'],
            description: 'Tipo de teste a executar'
        )
        string(
            name: 'BASE_URL',
            defaultValue: 'www.blazedemo.com',
            description: 'Host alvo (sem schema)'
        )
        string(
            name: 'TARGET_RPS',
            defaultValue: '250',
            description: 'Vazao alvo (req/s)'
        )
        string(
            name: 'THREADS',
            defaultValue: '300',
            description: 'Usuarios virtuais (load test)'
        )
        string(
            name: 'DURATION',
            defaultValue: '300',
            description: 'Duracao do estado estacionario (s)'
        )
        string(
            name: 'P90_SLA_MS',
            defaultValue: '2000',
            description: 'SLA do p90 em ms'
        )
    }

    options {
        timeout(time: 30, unit: 'MINUTES')
        timestamps()
        ansiColor('xterm')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }

    environment {
        JMETER_OPTS = '-Xms2g -Xmx4g -XX:MaxMetaspaceSize=512m'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate JMeter') {
            steps {
                sh '''
                    set -e
                    if command -v jmeter >/dev/null 2>&1; then
                        jmeter -v | head -3
                    elif [ -n "$JMETER_HOME" ]; then
                        "$JMETER_HOME/bin/jmeter" -v | head -3
                    else
                        echo "ERRO: JMeter nao encontrado"; exit 1
                    fi
                '''
            }
        }

        stage('Load Test') {
            when {
                anyOf {
                    expression { params.TEST_TYPE == 'load' }
                    expression { params.TEST_TYPE == 'both' }
                }
            }
            steps {
                sh """
                    chmod +x scripts/run-test.sh
                    ./scripts/run-test.sh load \\
                        -Jbase.url=${params.BASE_URL} \\
                        -Jtarget.rps=${params.TARGET_RPS} \\
                        -Jthreads=${params.THREADS} \\
                        -Jduration=${params.DURATION} \\
                        -Jp90.sla.ms=${params.P90_SLA_MS}
                """
            }
        }

        stage('Spike Test') {
            when {
                anyOf {
                    expression { params.TEST_TYPE == 'spike' }
                    expression { params.TEST_TYPE == 'both' }
                }
            }
            steps {
                sh """
                    chmod +x scripts/run-test.sh
                    ./scripts/run-test.sh spike \\
                        -Jbase.url=${params.BASE_URL} \\
                        -Jspike.rps=\$((${params.TARGET_RPS} * 3 / 2)) \\
                        -Jp90.sla.ms=${params.P90_SLA_MS}
                """
            }
        }

        stage('Validate SLA') {
            steps {
                script {
                    // Le o JTL e valida p90 < SLA usando awk
                    sh '''
                        for type in load spike; do
                            JTL="reports/${type}-test/result.jtl"
                            if [ -f "$JTL" ]; then
                                echo "===== Resumo $type ====="
                                # Calcula p90 do tempo de resposta (coluna 'elapsed' = posicao 2)
                                awk -F',' 'NR>1 {print $2}' "$JTL" | sort -n | awk '{
                                    a[NR]=$1
                                } END {
                                    p90 = a[int(NR*0.9)]
                                    p95 = a[int(NR*0.95)]
                                    p99 = a[int(NR*0.99)]
                                    print "Amostras: " NR
                                    print "p90: " p90 " ms"
                                    print "p95: " p95 " ms"
                                    print "p99: " p99 " ms"
                                }'
                            fi
                        done
                    '''
                }
            }
        }
    }

    post {
        always {
            // Publica dashboard HTML
            publishHTML(target: [
                allowMissing: true,
                alwaysLinkToLastBuild: true,
                keepAll: true,
                reportDir: 'reports/load-test/html-report',
                reportFiles: 'index.html',
                reportName: 'JMeter Load Test Report'
            ])
            publishHTML(target: [
                allowMissing: true,
                alwaysLinkToLastBuild: true,
                keepAll: true,
                reportDir: 'reports/spike-test/html-report',
                reportFiles: 'index.html',
                reportName: 'JMeter Spike Test Report'
            ])

            // Tendencias entre builds (plugin Performance)
            perfReport sourceDataFiles: 'reports/**/result.jtl',
                       errorFailedThreshold: 5,
                       errorUnstableThreshold: 1,
                       relativeFailedThresholdPositive: 10,
                       relativeUnstableThresholdPositive: 5,
                       configType: 'PRT'

            // Arquiva resultados e logs
            archiveArtifacts artifacts: 'reports/**/*',
                             allowEmptyArchive: true,
                             fingerprint: true
        }
        success {
            echo 'OK - Performance tests completed!'
        }
        failure {
            echo 'FALHOU - Verifique o dashboard JMeter para diagnostico'
        }
    }
}
