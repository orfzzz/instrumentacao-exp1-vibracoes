# Experimento 1: medição de vibrações com acelerômetro e martelo de impacto

Código e dados do Experimento 1 da disciplina Instrumentação em Acústica e Vibrações (Engenharia Acústica, UFSM), 2026.

Autores: J. O. Alves, L. S. Marques e V. V. Gambini.

## Conteúdo

```
analise_exp1.m                  análise completa, em seções (na ordem da apresentação)
dados/
  calibracao_26-Oct-2026.mat    ajuste indireto dos três eixos com o calibrador HBK 4294
  medicoes_26-Oct-2026.mat      motor ligado, impacto simples e impacto duplo
```

Cada seção do script (`%%`) corresponde a uma parte dos resultados. Os slides da apresentação indicam, em cada gráfico, a seção que o gerou.

## Montagem

- Motor sobre uma plataforma suspensa por 5 molas (16,8 N/m cada).
- Acelerômetro triaxial HBK 4525-B (n.º 52891), fixado com cera de abelha.
- Martelo de impacto HBK 8206-003 (n.º 55586) com ponta de cerâmica.
- Aquisição: NI 9234 em chassi cDAQ-9171, a 51,2 kHz.

## Dados

Os sinais são objetos `itaAudio`, amostrados a 51,2 kHz, com 30 s cada, ainda **sem** o fator de calibração (FC).

- **`calibracao_26-Oct-2026.mat`:** `FC_eixo_x`, `FC_eixo_y` e `FC_eixo_z`, calculados no dia, e as gravações do calibrador em cada eixo (`calib_measurement_<eixo>_sFC`).
- **`medicoes_26-Oct-2026.mat`:**
  - `meas_forcado`: motor ligado;
  - `meas_livre`: impacto simples;
  - `meas_livre_double_hit`: impacto duplo;
  - `info`: sensibilidades usadas na aquisição, massa e rigidez do sistema.

Cada medição tem os três eixos do acelerômetro (`eixo_<eixo>_sFC`, em m/s²) e o martelo (`martelo`, em N).

**Correção da força.** A aquisição usou a sensibilidade de outro martelo (n.º 55599, 20,35 mV/N). O martelo usado foi o n.º 55586, de 1,13 mV/N. Por isso o script multiplica a força salva por 20,35/1,13 = 18,0.

## Análises

1. Ajuste indireto: FC de cada eixo (10 m/s² RMS a 159,2 Hz).
2. Configuração 1: aceleração e espectro com o motor ligado.
3. Configuração 2: força, aceleração, espectros e FRF (acelerância) dos impactos simples e duplo.
4. Amortecimento pelo decremento logarítmico da resposta livre.
5. Janela no impacto simples: a força é zerada antes do repique, com uma meia janela de Hann de 100 amostras (metade direita de uma Hann de 200). A FRF é calculada com a janela só na força e com a mesma janela na força e na aceleração.
6. FRF teórica do modelo massa-mola comparada com a medida.

## Como rodar

Requisitos:
- MATLAB (R2025a ou mais novo, pelo `theme`) com a Signal Processing Toolbox;
- [ITA-Toolbox](https://www.ita-toolbox.org/) no path.

Abra `analise_exp1.m` e rode. As tabelas saem na janela de comandos e as figuras vão para `figs/` (PDF e PNG). Para gerar só algumas figuras, mude a variável `FIGURAS` no início do script.
