%% Run FOC_EV_Traction_WLTP simulation and summarize EV traction KPIs
clear; clc;
projDir = fileparts(mfilename('fullpath'));
addpath(projDir);

% Choose 'quick_100s' (fast check) or 'full_1800s' (or 'csv', 'your_wltp.csv')
setup_wltp('quick_100s');

mdlPath = fullfile(projDir, 'FOC_EV_Traction_WLTP.slx');
load_system(mdlPath);
set_param('FOC_EV_Traction_WLTP', 'StopTime', num2str(wltp_ref.Time(end)));

out = sim('FOC_EV_Traction_WLTP');

t = out.v_log.Time;
v = out.v_log.Data;
vref = out.vref_log.Data;
Tref = out.Tref_log.Data;
Pelec = out.Pelec_log.Data;

err = v - vref;
dist_km = trapz(t, max(0, v)) / 1000;
E_total_kWh = trapz(t, Pelec) / 3.6e6;
E_mot_kWh = trapz(t, max(0, Pelec)) / 3.6e6;
E_regen_kWh = trapz(t, max(0, -Pelec)) / 3.6e6;

fprintf('\n=== Simulation Summary ===\n');
fprintf('Duration:          %.1f s\n', t(end));
fprintf('Distance driven:   %.3f km\n', dist_km);
fprintf('Max speed:         %.2f m/s (%.1f km/h)\n', max(v), max(v)*3.6);
fprintf('RMS speed error:   %.3f m/s (%.2f km/h)\n', sqrt(mean(err.^2)), sqrt(mean(err.^2))*3.6);
fprintf('Max |speed error|: %.3f m/s (%.2f km/h)\n', max(abs(err)), max(abs(err))*3.6);
fprintf('Peak torque cmd:   [%.1f, %.1f] Nm\n', min(Tref), max(Tref));
fprintf('Peak elec power:   %.1f kW motoring / %.1f kW regen\n', max(Pelec)/1e3, min(Pelec)/1e3);
fprintf('Energy (net):      %.4f kWh (motoring %.4f kWh, regen %.4f kWh)\n', ...
    E_total_kWh, E_mot_kWh, E_regen_kWh);
if dist_km > 0.01
    fprintf('Consumption:       %.1f Wh/km\n', E_total_kWh*1000/dist_km);
end
