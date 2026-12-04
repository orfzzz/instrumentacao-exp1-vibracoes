%% Experimento 1: medição de vibrações com acelerômetro e martelo de impacto
% Análise completa, na ordem da apresentação: ajuste indireto, configuração 1 (motor ligado),
% configuração 2 (impactos simples e duplo), amortecimento, janela no impacto simples e FRF teórica.
% Dados (pasta dados/): calibracao_26-Oct-2026.mat e medicoes_26-Oct-2026.mat.
% Requer a ITA-Toolbox no path (os sinais são objetos itaAudio); cálculos e gráficos usam as
% funções dela (ita_time_crop, ita_divide_spk, ita_smooth_frequency, ita_plot_time, ita_plot_freq).
% Figuras salvas em figs/ (PDF para os slides e PNG para conferir).
%
% Correções em relação ao que foi salvo no dia:
% - força: o martelo usado foi o HBK 8206-003 n.º 55586 (1,13 mV/N), mas a aquisição usou a
%   sensibilidade do n.º 55599 (20,35 mV/N). Força real = força salva x 20,35/1,13 = x18,0;
% - massa: plataforma (0,994 kg) + acelerômetro (6 g).

clear; clc; close all
pasta = fileparts(mfilename('fullpath'));
cd(pasta);                                       % trabalha na pasta do script

% Figuras a gerar: 'todas', {} (nenhuma) ou uma lista de nomes, ex.: {'frf_simples', 'frf_janela'}.
% Os cálculos e as tabelas impressas rodam sempre.
FIGURAS = 'todas';
gera = @(nome) (ischar(FIGURAS) && strcmp(FIGURAS, 'todas')) || any(strcmp(FIGURAS, nome));

D = load(fullfile('dados', 'medicoes_26-Oct-2026.mat'));
C = load(fullfile('dados', 'calibracao_26-Oct-2026.mat'));
FC = struct('x', C.FC_eixo_x, 'y', C.FC_eixo_y, 'z', C.FC_eixo_z);   % ajuste indireto salvo no dia
fs = 51200;                                      % [Hz]
sensMartelo = 1.13e-3;                           % [V/N] HBK 8206-003 n.º 55586
corrForca   = D.info.sens.hamm / sensMartelo;    % 20,35/1,13 = 18,0
m  = 0.994 + 0.006;                              % [kg] plataforma + acelerômetro (6 g)
k  = D.info.rigidez_sistema;                     % [N/m] 5 molas x 16,8 N/m = 84 N/m
fn = sqrt(k / m) / (2*pi);                       % [Hz] ~1,46 Hz
fprintf('Modelo massa-mola: m = %.4f kg, k = %.1f N/m, fn = %.3f Hz\n', m, k, fn)

% Unidades ficam vazias de propósito: o ITA usa referência 1 (dB re 1 m/s², re 1 N),
% igual ao texto da apresentação. Com unidade, ele usaria 1 µm/s² e 1 µN.
% Cada cor tem um só significado; com mais de 2 curvas no gráfico, linhas finas.
cores = struct('x', [0 .447 .741], 'y', [.85 .325 .098], 'z', [.2 .6 .2], ...
               'forca', [.49 .18 .56], 'frf', [0 .5 .55], 'semFC', [.93 0 .55], ...
               'suave', [0 0 0], 'original', [.6 .6 .6], 'soForca', [.85 .325 .098], ...
               'mesmaJanela', [.49 .18 .56]);
rot = struct('t', 'Tempo, {\itt} (s)', 'tms', 'Tempo, {\itt} (ms)', 'f', 'Frequência, {\itf} (Hz)', ...
             'a', 'Aceleração, {\ita} (m/s^2)', 'F', 'Força, {\itF} (N)', ...
             'La', '{\itL_a} (dB re 1 m/s^2)', 'LF', '{\itL_F} (dB re 1 N)', ...
             'H', '|{\itA}({\itf})| (dB re 1 (m/s^2)/N)', 'aAbs', '|{\ita}| (m/s^2)');
eixos = ["x" "y" "z"];

%% Ajuste indireto: o calibrador HBK 4294 impõe 10 m/s² RMS em 159,2 Hz
% FC = 10 m/s² / aceleração lida em 159,2 Hz, um por eixo (calculado e salvo no dia).
fprintf('\nAjuste indireto\nEixo   a lida (m/s²)      FC\n')
for e = eixos
    fprintf('  %s      %8.2f      %.4f\n', upper(e), 10 / FC.(e), FC.(e))
end

if gera('calib_tempo')                           % 3 eixos lado a lado, 20 ms a partir de t = 1 s
    [fig, tl] = nova_figura(20, 8, 3);
    for i = 1:3
        s = C.("calib_measurement_" + eixos(i) + "_sFC");
        trecho = ita_time_crop(s, [1 1.02], 'time');
        ax = nexttile(tl);
        plot_tempo(trecho, ax, cores.semFC, 0.6);
        plot_tempo(trecho * FC.(eixos(i)), ax, cores.(eixos(i)), 0.8);
        escala_tempo(ax, 1e3, 0);  yline(ax, 10*sqrt(2)*[-1 1], '--k');
        ylim(ax, [-20 20]);  xlabel(ax, rot.tms);  title(ax, "Eixo " + upper(eixos(i)), 'FontWeight', 'normal');
        if i == 1, ylabel(ax, rot.a); else, ax.YTickLabel = []; end
    end
    lg = legend(nexttile(tl, 3), 'Sem FC', 'Com FC', 'Referência (\pm10\surd2 m/s^2)', 'Orientation', 'horizontal');
    lg.Layout.Tile = 'south';
    salvar_figura(fig, 'calib_tempo')
end

if gera('calib_espectro_lado')                   % 3 eixos lado a lado; "sem FC" mais grosso por baixo
    [fig, tl] = nova_figura(24, 9, 3);
    xlabel(tl, rot.f, 'FontSize', 9);
    for i = 1:3
        s = C.("calib_measurement_" + eixos(i) + "_sFC");
        ax = nexttile(tl);
        plot_freq(s, ax, cores.semFC, 0.9, 'nodb', true);
        plot_freq(s * FC.(eixos(i)), ax, cores.(eixos(i)), 0.3, 'nodb', true);
        eixo_log(ax, s.freqVector, [1 100 1e4]);  eixo_acel(ax);  xlabel(ax, '');
        title(ax, "Eixo " + upper(eixos(i)), 'FontWeight', 'normal');
        if i == 1, ylabel(ax, rot.aAbs); else, ax.YTickLabel = []; end
        if i == 2, legend(ax, 'Sem FC', 'Com FC', 'Location', 'southwest'); end
    end
    salvar_figura(fig, 'calib_espectro_lado')
end

if gera('calib_espectro_z')                      % eixo Z + detalhe linear em 159,2 Hz
    s = C.calib_measurement_z_sFC;  sFC = s * FC.z;
    [fig, ax] = nova_figura(20, 8.5);
    plot_freq(s, ax, cores.semFC, 0.5, 'nodb', true);  plot_freq(sFC, ax, cores.z, 0.5, 'nodb', true);
    eixo_log(ax, s.freqVector);  eixo_acel(ax);  xlabel(ax, rot.f);  ylabel(ax, rot.aAbs);
    legend(ax, 'Sem FC', 'Com FC', 'Location', 'northoutside', 'Orientation', 'horizontal');
    det = axes(fig, 'Position', [0.22 0.52 0.24 0.26]);
    ita_plot_freq(s,   'axes_handle', det, 'figure_handle', fig, 'nodb', true, 'hold', 'on', ...
                  'linfreq', true, 'plotargs', {'.-', 'Color', cores.semFC, 'MarkerSize', 10}, 'linewidth', 0.6);
    ita_plot_freq(sFC, 'axes_handle', det, 'figure_handle', fig, 'nodb', true, 'hold', 'on', ...
                  'linfreq', true, 'plotargs', {'.-', 'Color', cores.z, 'MarkerSize', 10}, 'linewidth', 0.6);
    legend(det, 'off');  title(det, '');
    yline(det, 10, '--k', 'Referência: 10 m/s^2', 'FontSize', 6, 'LabelHorizontalAlignment', 'left');
    set(det, 'XScale', 'linear', 'XLim', [158.9 159.4], 'YLim', [9.4 11], 'FontSize', 7, 'YScale', 'linear');
    det.XTickMode = 'auto';  det.YTickMode = 'auto';  det.XTickLabelMode = 'auto';  det.YTickLabelMode = 'auto';
    xlabel(det, '{\itf} (Hz)');  ylabel(det, '|{\ita}| (m/s^2)');
    salvar_figura(fig, 'calib_espectro_z')
end

%% Configuração 1: motor ligado (eixo Z, direção da mola)
z = D.meas_forcado.eixo_z_sFC * FC.z;
fz = z.freqVector;  Az = abs(z.freqData);
[~, iPico] = max(Az .* (fz > 0.5 & fz < 10));
fprintf('\nMotor ligado (Z): valor eficaz %.2f m/s², maior pico em %.3f Hz\n', rms(z.time), fz(iPico))
if gera('motor_tempo')
    [fig, ax] = nova_figura(20, 7);
    plot_tempo(z, ax, cores.z, 0.5);  escala_tempo(ax, 1, 0);
    xlim(ax, [0 30]);  xlabel(ax, rot.t);  ylabel(ax, rot.a);
    salvar_figura(fig, 'motor_tempo')
end
if gera('motor_espectro')
    [fig, ax] = nova_figura(20, 8.5);
    plot_freq(z, ax, cores.z, 0.8);  linha_fn(ax, fn, 'top');
    eixo_log(ax, z.freqVector);  xlabel(ax, rot.f);  ylabel(ax, rot.La);
    salvar_figura(fig, 'motor_espectro')
end

%% Configuração 2: impactos (recorte de 28 s, começando 0,1 s antes do pico de força)
% FRF = acelerância A(f) = a(f)/F(f), pela divisão dos espectros (ita_divide_spk, modo linear).
casos = struct('campo', {'meas_livre', 'meas_livre_double_hit'}, 'nome', {'simples', 'duplo'});
fprintf('\nImpactos (t = 0 no pico de força)\n')
for c = 1:2
    S = D.(casos(c).campo);
    [~, i0] = max(abs(S.martelo.time));  t0 = S.martelo.timeVector(i0);
    recorte = @(x) ita_time_crop(x, [t0 - 0.1, t0 + 27.9], 'time');
    F = recorte(S.martelo) * corrForca;
    a = recorte(S.eixo_z_sFC * FC.z);
    H = ita_divide_spk(a, F, 'mode', 'linear');
    R(c) = struct('F', F, 'a', a, 'H', H, 'nome', casos(c).nome); %#ok<SAGROW>

    % toques do martelo: picos acima de 5 % do golpe principal, separados de pelo menos 5 ms
    [pk, loc] = findpeaks(F.time, 'MinPeakHeight', 0.05 * max(F.time), 'MinPeakDistance', round(0.005 * fs));
    tToque = (loc - loc(1)) / fs * 1e3;
    fH = H.freqVector;  [~, iH] = max(abs(H.freqData) .* (fH > 0.5 & fH < 10));
    fprintf('  %-8s toques em %s ms, com %s N; pico da FRF em %.3f Hz\n', casos(c).nome, ...
        mat2str(round(tToque', 1)), mat2str(round(pk', 0)), fH(iH))

    nome = "impacto_" + casos(c).nome;
    if gera(nome + "_tempo_lado")                % força | aceleração
        [fig, tl] = nova_figura(20, 7, 2);
        ax = nexttile(tl);  plot_tempo(F, ax, cores.forca, 0.8);  escala_tempo(ax, 1e3, -0.1);
        xlim(ax, [-10 120]);  xlabel(ax, rot.tms);  ylabel(ax, rot.F);
        ax = nexttile(tl);  plot_tempo(a, ax, cores.z, 0.8);      escala_tempo(ax, 1e3, -0.1);
        xlim(ax, [-10 120]);  xlabel(ax, rot.tms);  ylabel(ax, {'Eixo Z', rot.a});
        salvar_figura(fig, nome + "_tempo_lado")
    end
    if gera(nome + "_espectro_forca")
        fig = espectro_suave(F, 1/3, cores.forca, rot.LF, rot.f, cores.suave);
        salvar_figura(fig, nome + "_espectro_forca")
    end
    if gera(nome + "_espectro_acel")
        fig = espectro_suave(a, 1/3, cores.z, rot.La, rot.f, cores.suave);
        salvar_figura(fig, nome + "_espectro_acel")
    end
    if gera("frf_" + casos(c).nome)
        fig = espectro_suave(H, 1/12, cores.frf, rot.H, rot.f, cores.suave, 'northoutside');
        linha_fn(gca, fn, 'bottom');
        detalhe_repique(fig, H, [50 400]);
        salvar_figura(fig, "frf_" + casos(c).nome)
    end
end

%% Amortecimento: decremento logarítmico da resposta livre (impacto simples, eixo Z)
% Só o modo de 1,43 Hz (passa-faixa de 0,8 a 3 Hz, em 200 Hz para o filtro ficar bem condicionado);
% os picos decaem como e^(-sigma t); zeta = sigma / sqrt(sigma² + wd²).
fsBaixa = 200;
x = resample(R(1).a.time, fsBaixa, fs);
[zz, pp, kk] = butter(2, [0.8 3] / (fsBaixa/2));
x = filtfilt(zp2sos(zz, pp, kk), 1, x);
t = (0:numel(x)-1)' / fsBaixa - 0.1;             % t = 0 no golpe
[pk, loc] = findpeaks(x .* (t > 0), 'MinPeakDistance', round(0.5 * fsBaixa));
tp = t(loc);                                     % pula o 1º segundo (transitório do filtro) e os picos
usa = tp > 1 & pk > 0.1 * max(pk(tp > 1));       % pequenos do fim, onde o ruído pesa no logaritmo
p = polyfit(tp(usa), log(pk(usa)), 1);  sigma = -p(1);
fH = R(1).H.freqVector;  [~, iH] = max(abs(R(1).H.freqData) .* (fH > 0.5 & fH < 10));
wd = 2*pi * fH(iH);                              % frequência natural amortecida (pico da FRF)
zeta = sigma / sqrt(sigma^2 + wd^2);
fprintf('\nAmortecimento (impacto simples): sigma = %.3f 1/s, zeta = %.2f %%, amplitude cai à metade em %.1f s\n', ...
    sigma, 100*zeta, log(2)/sigma)
if gera('impacto_simples_decaimento')
    [fig, ax] = nova_figura(20, 7);  hold(ax, 'on')
    plot(ax, t, x, 'Color', cores.z, 'LineWidth', 0.6)
    plot(ax, tp(usa), pk(usa), 'ok', 'MarkerSize', 3, 'MarkerFaceColor', 'k')
    tt = linspace(0, 27, 200);
    plot(ax, tt, exp(polyval(p, tt)), '--k', 'LineWidth', 0.8)
    xlim(ax, [0 27]);  xlabel(ax, rot.t);  ylabel(ax, {'Eixo Z, de 0,8 a 3 Hz', rot.a});
    legend(ax, 'Aceleração filtrada', 'Picos usados no ajuste', ...
        sprintf('e^{-\\sigma t}: \\zeta = %s %%', numero_br(100*zeta, 1)), 'Location', 'northeast')
    salvar_figura(fig, 'impacto_simples_decaimento')
end

%% Janela no impacto simples: tirar o repique da força
% O repique começa 40,1 ms depois do golpe; entre os dois toques a força é só um resíduo (~ -0,3 N).
% Janela: 1 até 37 ms, meia Hann de 100 amostras (37 a 39 ms) e zero a partir de 39 ms.
% Duas versões: (A) janela só na força e (B) a mesma janela na força e na aceleração.
F = R(1).F;  a = R(1).a;
iGolpe = round(0.1 * fs) + 1;                    % o recorte começa 0,1 s antes do pico
iFim = iGolpe + round(39e-3 * fs);  nRampa = 100;
w = zeros(F.nSamples, 1);  w(1:iFim-nRampa) = 1;
hann2 = hann(2*nRampa);  w(iFim-nRampa+1:iFim) = hann2(nRampa+1:end);
Fw = F;  Fw.time = F.time .* w;
aw = a;  aw.time = a.time .* w;
H  = R(1).H;
HA = ita_divide_spk(a, Fw, 'mode', 'linear');    % (A) só a força janelada
HB = ita_divide_spk(aw, Fw, 'mode', 'linear');   % (B) mesma janela nos dois
fH = H.freqVector;  faixa = fH >= 50 & fH <= 400;  baixa = fH > 0.5 & fH < 10;
fprintf('\nJanela no impacto simples (zera a partir de 39 ms)\n')
for v = {H, 'original'; HA, 'só na força'; HB, 'mesma janela'}'
    L = 20*log10(abs(v{1}.freqData));  [~, iv] = max(L .* baixa - 1e9 * ~baixa);
    Ls = movmean(L(faixa), round(2 / (fH(2) - fH(1))));   % média em 2 Hz: ondulação lenta
    fprintf('  %-13s pico em %.3f Hz | ondulação de 50 a 400 Hz: %.1f dB\n', v{2}, fH(iv), max(Ls) - min(Ls))
end

if gera('janela_tempo_aplicada')                 % força | aceleração originais, com a janela (eixo direito)
    [fig, tl] = nova_figura(20, 7, 2);
    tms = ((0:F.nSamples-1)' - (iGolpe - 1)) / fs * 1e3;
    mostra = tms >= -5 & tms <= 60;
    sinais = {F, cores.forca, rot.F, 'Força', [-10 180]; a, cores.z, {'Eixo Z', rot.a}, 'Aceleração', [-300 160]};
    for i = 1:2
        ax = nexttile(tl);
        yyaxis(ax, 'left');  hold(ax, 'on')
        plot(ax, tms(mostra), sinais{i,1}.time(mostra), '-', 'Color', sinais{i,2}, 'LineWidth', 0.8)
        ylabel(ax, sinais{i,3});  ax.YColor = 'k';  ylim(ax, sinais{i,5})
        yyaxis(ax, 'right');                     % janela = 1 no pico positivo do sinal e 0 no zero dele
        plot(ax, tms(mostra), w(mostra), '--k', 'LineWidth', 0.8)
        ax.YColor = 'k';  ylim(ax, sinais{i,5} / max(sinais{i,1}.time(mostra)));
        yticks(ax, [0 0.5 1]);  yticklabels(ax, {'0', '0,5', '1'});  if i == 2, ylabel(ax, 'Janela'); end
        xlim(ax, [-5 60]);  xlabel(ax, rot.tms);  grid(ax, 'on');  box(ax, 'on')
        legend(ax, sinais{i,4}, 'Janela', 'Location', 'southwest')
    end
    salvar_figura(fig, 'janela_tempo_aplicada')
end

if gera('janela_tempo_lado')                     % versão (B): a mesma janela na força | na aceleração
    [fig, tl] = nova_figura(20, 7, 2);
    tms = ((0:F.nSamples-1)' - (iGolpe - 1)) / fs * 1e3;
    mostra = tms >= -5 & tms <= 60;
    pares = {F, Fw, cores.forca, rot.F, 'Força'; a, aw, cores.z, {'Eixo Z', rot.a}, 'Aceleração'};
    for i = 1:2
        ax = nexttile(tl);  hold(ax, 'on')
        plot(ax, tms(mostra), pares{i,1}.time(mostra), '-', 'Color', cores.original, 'LineWidth', 1.2)
        plot(ax, tms(mostra), pares{i,2}.time(mostra), '-', 'Color', pares{i,3}, 'LineWidth', 0.8)
        xline(ax, [37 39], ':k')
        xlim(ax, [-5 60]);  xlabel(ax, rot.tms);  ylabel(ax, pares{i,4});  grid(ax, 'on');  box(ax, 'on')
        legend(ax, [pares{i,5} ' original'], [pares{i,5} ' janelada'], 'Location', 'northeast')
    end
    salvar_figura(fig, 'janela_tempo_lado')
end

if gera('janela_espectro_forca')                 % espectro da força original x janelada
    [fig, ax] = nova_figura(20, 8.5);
    plot_freq(F, ax, cores.original, 0.8);  plot_freq(Fw, ax, cores.forca, 0.5);
    eixo_log(ax, F.freqVector);  xlabel(ax, rot.f);  ylabel(ax, rot.LF);
    legend(ax, 'Força original (com repique)', 'Força janelada (sem repique)', 'Location', 'southwest')
    salvar_figura(fig, 'janela_espectro_forca')
end

if gera('janela_espectro_acel')                  % espectro da aceleração original x janelada (versão B)
    [fig, ax] = nova_figura(20, 8.5);
    plot_freq(a, ax, cores.original, 0.8);  plot_freq(aw, ax, cores.z, 0.5);
    eixo_log(ax, a.freqVector);  xlabel(ax, rot.f);  ylabel(ax, rot.La);
    legend(ax, 'Aceleração original', 'Aceleração janelada (zerada a partir de 39 ms)', 'Location', 'southwest')
    salvar_figura(fig, 'janela_espectro_acel')
end

if gera('frf_janela')                            % 3 curvas na faixa toda: linhas finas
    [fig, ax] = nova_figura(20, 8.5);
    curvas = {H, cores.original, 'Original'; HA, cores.soForca, '(A) Janela só na força'; ...
              HB, cores.mesmaJanela, '(B) Mesma janela nos dois sinais'};
    for i = 1:3, plot_freq(curvas{i,1}, ax, curvas{i,2}, 0.5); end
    eixo_log(ax, fH);  linha_fn(ax, fn, 'bottom');
    xlabel(ax, rot.f);  ylabel(ax, rot.H);
    legend(ax, curvas(:, 3), 'Location', 'northwest')
    salvar_figura(fig, 'frf_janela')
end

%% FRF teórica (massa-mola sem amortecimento) x experimental
if gera('frf_teorica')
    fT = logspace(log10(0.5), 2, 20000);  wT = 2*pi*fT;
    Ht = abs(-wT.^2 ./ (k - m*wT.^2));           % acelerância teórica (1/kg)
    [fig, tl] = nova_figura(20, 8, 2);
    for c = 1:2
        ax = nexttile(tl);
        ita_plot_freq(R(c).H, 'figure_handle', fig, 'axes_handle', ax, 'hold', 'on', 'nodb', true, ...
                      'linewidth', 0.6, 'plotargs', {'Color', cores.frf});
        estilo(ax);
        plot(ax, fT, Ht, 'Color', cores.suave, 'LineWidth', 1);
        linha_fn(ax, fn, 'bottom');
        eixo_log(ax, R(c).H.freqVector, [0.5 1 2 5 10 20 50 100]);  xlim(ax, [0.5 100]);
        set(ax, 'YScale', 'log', 'YLim', [0.1 1000], 'YTick', [0.1 1 10 100 1000], ...
                'YTickLabel', {'0,1', '1', '10', '100', '1 000'});
        xlabel(ax, rot.f);  title(ax, "Impacto " + R(c).nome, 'FontWeight', 'normal');
        if c == 1, ylabel(ax, '|{\itA}({\itf})| (kg^{-1})'); else, ax.YTickLabel = []; end
    end
    lg = legend(nexttile(tl, 1), 'Experimental', 'Teórica (massa-mola, sem amortecimento)', 'Orientation', 'horizontal');
    lg.Layout.Tile = 'south';
    salvar_figura(fig, 'frf_teorica')
end

%% Funções locais
function [fig, alvo] = nova_figura(largura, altura, nPaineis)
% Figura em cm, tema claro. Com nPaineis, devolve um tiledlayout 1 x n (painéis lado a lado).
fig = figure('Units', 'centimeters', 'Position', [2 2 largura altura], 'Color', 'w');
theme(fig, 'light');
set(fig, 'DefaultAxesFontSize', 9, 'DefaultAxesFontName', 'Helvetica');
if nargin < 3
    alvo = axes(fig);
else
    alvo = tiledlayout(fig, 1, nPaineis, 'TileSpacing', 'compact', 'Padding', 'compact');
end
end

function plot_tempo(sinal, ax, cor, lw)
ita_plot_time(sinal, 'figure_handle', ancestor(ax, 'figure'), 'axes_handle', ax, 'hold', 'on', ...
              'linewidth', lw, 'plotargs', {'Color', cor});
estilo(ax);
end

function plot_freq(sinal, ax, cor, lw, varargin)
ita_plot_freq(sinal, 'figure_handle', ancestor(ax, 'figure'), 'axes_handle', ax, 'hold', 'on', ...
              'linewidth', lw, 'plotargs', {'Color', cor}, varargin{:});
estilo(ax);
end

function estilo(ax)
% Desfaz o que o ITA põe por conta própria (título, legenda automática, rótulos).
hold(ax, 'on');  grid(ax, 'on');  box(ax, 'on');  title(ax, '');  legend(ax, 'off');
xlabel(ax, '');  ylabel(ax, '');
ax.FontSize = 9;
end

function escala_tempo(ax, fator, deslocamento)
% O ITA plota em segundos desde o início do recorte; aqui t = 0 vai para o pico (e ms se fator = 1e3).
for l = findobj(ax, 'Type', 'line')'
    l.XData = fator * (l.XData + deslocamento);
end
ax.XLimMode = 'auto';  ax.XTickMode = 'auto';  ax.XTickLabelMode = 'auto';
ax.YLimMode = 'auto';  ax.YTickMode = 'auto';  ax.YTickLabelMode = 'auto';   % o ITA deixa o eixo Y simétrico
end

function eixo_log(ax, f, marcas)
% Eixo X log de f(2) até fs/2, rótulos em pt-BR.
if nargin < 3, marcas = [0.1 1 10 100 1e3 1e4]; end
lim = [f(2) f(end)];  marcas = marcas(marcas >= lim(1) & marcas <= lim(2));
set(ax, 'XScale', 'log', 'XLim', lim, 'XTick', marcas, 'XTickLabelRotation', 0, ...
        'XTickLabel', arrayfun(@numero_br, marcas, 'UniformOutput', false));
ax.YTickMode = 'auto';  ax.YTickLabelMode = 'auto';  ax.YLimMode = 'auto';
end

function eixo_acel(ax)
% Módulo da aceleração (m/s²) em escala log, de 1e-6 a 1e2, como no código da disciplina.
set(ax, 'YScale', 'log', 'YLim', [1e-6 1e2], 'YTick', 10.^(-6:2:2), ...
        'YTickLabel', {'10^{-6}', '10^{-4}', '0,01', '1', '100'});
end

function linha_fn(ax, fn, posicao)
xline(ax, fn, '--k', "{\itf}_n = " + numero_br(fn, 2) + " Hz", 'LabelOrientation', 'horizontal', ...
      'LabelVerticalAlignment', posicao, 'HandleVisibility', 'off');
end

function fig = espectro_suave(sinal, banda, cor, rotY, rotX, corSuave, posLegenda)
% Curva bruta + suavizada em fração de oitava (ita_smooth_frequency) por cima.
if nargin < 7, posLegenda = 'southwest'; end
[fig, ax] = nova_figura(20, 8.5);
plot_freq(sinal, ax, cor, 0.5);
plot_freq(ita_smooth_frequency(sinal, 'bandwidth', banda), ax, corSuave, 0.8);
eixo_log(ax, sinal.freqVector);  xlabel(ax, rotX);  ylabel(ax, rotY);
legend(ax, 'Bruto', "Suavizado (1/" + round(1/banda) + " de oitava)", 'Location', posLegenda);
end

function detalhe_repique(fig, H, faixa)
% Detalhe da FRF em eixo linear, só com a moldura e as frequências inicial e final:
% serve para ver a ondulação residual do repique.
set(findobj(fig, 'Type', 'axes'), 'YLim', [-105 95]);   % mesma escala nas 2 FRFs e espaço para o detalhe
det = axes(fig, 'Position', [0.44 0.58 0.28 0.20]);
ita_plot_freq(H, 'figure_handle', fig, 'axes_handle', det, 'hold', 'on', 'linfreq', true, ...
              'linewidth', 0.6, 'plotargs', {'Color', [0 .5 .55]});
f = H.freqVector;  LH = 20*log10(abs(H.freqData(f >= faixa(1) & f <= faixa(2))));
set(det, 'XScale', 'linear', 'XLim', faixa, 'YLim', prctile(LH, [0.5 99.5]) + [-1 1], 'FontSize', 7, ...
         'XTick', faixa, 'XTickLabel', {num2str(faixa(1)) + " Hz", num2str(faixa(2)) + " Hz"}, 'YTick', []);
grid(det, 'off');  box(det, 'on');  legend(det, 'off');  title(det, '');  xlabel(det, '');  ylabel(det, '');
end

function txt = numero_br(valor, casas)
if nargin < 2, txt = num2str(valor); else, txt = sprintf('%.*f', casas, valor); end
txt = strrep(txt, '.', ',');
if valor >= 1000 && valor == round(valor), txt = regexprep(txt, '(\d)(?=(\d{3})+$)', '$1 '); end
end

function salvar_figura(fig, nome)
% Salva em figs/<nome>.pdf (vetorial, para os slides) e .png (para conferir), com vírgula decimal
% nos eixos lineares. O PNG passa pela pasta temporária: o exportador falha com acento no caminho.
if ~exist('figs', 'dir'), mkdir('figs'); end
for ax = findobj(fig, 'Type', 'axes')'
    if strcmp(ax.YScale, 'linear'), ax.YTickLabel = strrep(ax.YTickLabel, '.', ','); end
    if strcmp(ax.XScale, 'linear'), ax.XTickLabel = strrep(ax.XTickLabel, '.', ','); end
end
nome = char(nome);
exportgraphics(fig, fullfile('figs', [nome '.pdf']), 'ContentType', 'vector')
temp = fullfile(tempdir, [nome '.png']);
exportgraphics(fig, temp, 'Resolution', 200)
movefile(temp, fullfile('figs', [nome '.png']), 'f')
close(fig)
end
