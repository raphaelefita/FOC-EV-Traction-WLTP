%% Analyze 1800s WLTP Class 3b simulation results and generate documentation plots
projDir = fileparts(mfilename('fullpath'));
if isempty(projDir), projDir = pwd; end
load(fullfile(projDir, 'wltp_1800s_results.mat'));

imgDir = fullfile(projDir, 'docs', 'images');
if ~exist(imgDir, 'dir'), mkdir(imgDir); end

t = double(v_log.Time(:));
v = double(v_log.Data(:));
vref = double(vref_log.Data(:));
Tref = double(Tref_log.Data(:));
Pelec = double(Pelec_log.Data(:));

% Align lengths if needed
n = min([numel(t), numel(v), numel(vref), numel(Tref), numel(Pelec)]);
t = t(1:n); v = v(1:n); vref = vref(1:n); Tref = Tref(1:n); Pelec = Pelec(1:n);

err_mps = v - vref;
err_kmh = err_mps * 3.6;
v_kmh = v * 3.6;
vref_kmh = vref * 3.6;

dist_km = trapz(t, max(0, v)) / 1000;
E_mot = trapz(t, max(0, Pelec)) / 3.6e6;
E_reg = trapz(t, max(0, -Pelec)) / 3.6e6;
E_net = trapz(t, Pelec) / 3.6e6;
reg_pct = 100 * E_reg / max(E_mot, 1e-9);
wh_per_km = E_net * 1000 / max(dist_km, 1e-9);
within_tol_pct = 100 * mean(abs(err_kmh) <= 2.0);

fprintf('=== OVERALL 1800s WLTP CLASS 3B KPIs ===\n');
fprintf('Samples:            %d (dt=%.4f s)\n', n, median(diff(t)));
fprintf('Duration:           %.1f s\n', t(end));
fprintf('Distance:           %.3f km\n', dist_km);
fprintf('Max Speed:          %.2f m/s (%.2f km/h)\n', max(v), max(v_kmh));
fprintf('RMS Speed Error:    %.4f m/s (%.3f km/h)\n', sqrt(mean(err_mps.^2)), sqrt(mean(err_kmh.^2)));
fprintf('Max |Speed Error|:  %.4f m/s (%.3f km/h)\n', max(abs(err_mps)), max(abs(err_kmh)));
fprintf('Within +-2 km/h:    %.2f %%\n', within_tol_pct);
fprintf('Torque Range:       [%.2f, %.2f] Nm\n', min(Tref), max(Tref));
fprintf('Peak Elec Power:    %.2f kW motoring | %.2f kW regen\n', max(Pelec)/1e3, min(Pelec)/1e3);
fprintf('Motoring Energy:    %.4f kWh\n', E_mot);
fprintf('Regen Energy:       %.4f kWh (%.1f %% recovered)\n', E_reg, reg_pct);
fprintf('Net Energy:         %.4f kWh\n', E_net);
fprintf('Consumption:        %.2f Wh/km (%.2f kWh/100km)\n', wh_per_km, wh_per_km/10);

phases = { ...
    'Low (0-589 s)',         0,    589; ...
    'Medium (589-1022 s)',   589,  1022; ...
    'High (1022-1477 s)',    1022, 1477; ...
    'Extra-High (1477-1800 s)', 1477, 1800};

fprintf('\n=== PER-PHASE BREAKDOWN ===\n');
p_Emot = zeros(4,1); p_Ereg = zeros(4,1); p_Enet = zeros(4,1); p_Whkm = zeros(4,1);
for k = 1:4
    idx = (t >= phases{k,2}) & (t <= phases{k,3});
    tk = t(idx); vk = v(idx); Pk = Pelec(idx); ek = err_kmh(idx);
    dk = trapz(tk, max(0, vk)) / 1000;
    em = trapz(tk, max(0, Pk)) / 3.6e6;
    er = trapz(tk, max(0, -Pk)) / 3.6e6;
    en = trapz(tk, Pk) / 3.6e6;
    whk = en * 1000 / max(dk, 1e-9);
    p_Emot(k) = em; p_Ereg(k) = er; p_Enet(k) = en; p_Whkm(k) = whk;
    fprintf('%-26s | Dist=%.3f km | Vmax=%.1f km/h | RMS=%.3f km/h | MaxErr=%.3f km/h | Mot=%.3f kWh | Reg=%.3f kWh | Net=%.3f kWh | %.1f Wh/km\n', ...
        phases{k,1}, dk, max(vk)*3.6, sqrt(mean(ek.^2)), max(abs(ek)), em, er, en, whk);
end

% Plot 1: Speed Tracking & Error
f1 = figure('Visible', 'off', 'Position', [100 100 1100 650], 'Color', 'w');
subplot(2,1,1);
plot(t, vref_kmh, 'k--', 'LineWidth', 1.2); hold on;
plot(t, v_kmh, 'Color', [0 0.447 0.741], 'LineWidth', 1.1);
xline(589, ':', 'Color', [0.4 0.4 0.4]); xline(1022, ':', 'Color', [0.4 0.4 0.4]); xline(1477, ':', 'Color', [0.4 0.4 0.4]);
text(480, 134, 'Low', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
text(805, 134, 'Medium', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
text(1250, 134, 'High', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
text(1638, 134, 'Extra-High', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
ylim([-5 152]); xlim([0 1800]); grid on;
ylabel('Speed (km/h)');
title('WLTP Class 3b Speed Tracking (1,500 kg EV IPMSM FOC)');
legend('Reference (WLTP Class 3b)', 'Actual Vehicle Speed', 'Location', 'northwest');

subplot(2,1,2);
fill([0 1800 1800 0], [-2 -2 2 2], [0.85 0.95 0.85], 'EdgeColor', 'none', 'FaceAlpha', 0.6); hold on;
plot(t, err_kmh, 'Color', [0.85 0.325 0.098], 'LineWidth', 0.9);
yline(2, 'g--', 'LineWidth', 0.9); yline(-2, 'g--', 'LineWidth', 0.9);
xlim([0 1800]); ylim([-2.5 2.5]); grid on;
xlabel('Time (s)'); ylabel('Tracking Error (km/h)');
legend('\pm2 km/h WLTP Tolerance', sprintf('Speed Error (RMS = %.3f km/h)', sqrt(mean(err_kmh.^2))), 'Location', 'northeast');
exportgraphics(f1, fullfile(imgDir, 'wltp_speed_tracking.png'), 'Resolution', 200);
close(f1);

% Plot 2: Torque & Electrical Power
f2 = figure('Visible', 'off', 'Position', [100 100 1100 650], 'Color', 'w');
subplot(2,1,1);
plot(t, Tref, 'Color', [0.2 0.4 0.7], 'LineWidth', 0.9);
xlim([0 1800]); grid on;
ylabel('Torque Command T_{ref} (Nm)');
title('Motor Torque Command & Electrical Power over WLTP Class 3b');

subplot(2,1,2);
area(t, max(0, Pelec)/1e3, 'FaceColor', [0.85 0.33 0.10], 'EdgeColor', 'none', 'FaceAlpha', 0.75); hold on;
area(t, min(0, Pelec)/1e3, 'FaceColor', [0.18 0.65 0.35], 'EdgeColor', 'none', 'FaceAlpha', 0.75);
xlim([0 1800]); grid on;
xlabel('Time (s)'); ylabel('Electrical Power (kW)');
legend(sprintf('Motoring (Peak %.1f kW, %.3f kWh)', max(Pelec)/1e3, E_mot), ...
       sprintf('Regen Braking (Peak %.1f kW, %.3f kWh)', min(Pelec)/1e3, E_reg), 'Location', 'northwest');
exportgraphics(f2, fullfile(imgDir, 'wltp_torque_power.png'), 'Resolution', 200);
close(f2);

% Plot 3: Per-Phase Energy Breakdown
f3 = figure('Visible', 'off', 'Position', [100 100 950 450], 'Color', 'w');
yyaxis left;
b = bar(1:4, [p_Emot, p_Ereg, p_Enet], 'grouped');
b(1).FaceColor = [0.85 0.33 0.10];
b(2).FaceColor = [0.18 0.65 0.35];
b(3).FaceColor = [0.15 0.45 0.75];
ylabel('Energy (kWh)');

yyaxis right;
plot(1:4, p_Whkm, 'ko-', 'LineWidth', 1.8, 'MarkerFaceColor', 'k', 'MarkerSize', 6);
ylabel('Net Consumption (Wh/km)');

set(gca, 'XTick', 1:4, 'XTickLabel', {'Low (0-589 s)', 'Medium (589-1022 s)', 'High (1022-1477 s)', 'Extra-High (1477-1800 s)'});
grid on;
title(sprintf('WLTP Class 3b Energy & Consumption Breakdown (Net: %.3f kWh | %.1f Wh/km)', E_net, wh_per_km));
legend('Motoring (kWh)', 'Regenerated (kWh)', 'Net (kWh)', 'Consumption (Wh/km)', 'Location', 'northwest');
exportgraphics(f3, fullfile(imgDir, 'wltp_phase_energy.png'), 'Resolution', 200);
close(f3);

fprintf('Saved plots to %s\n', imgDir);
