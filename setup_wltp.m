function wltp_ref = setup_wltp(mode, csvPath)
% SETUP_WLTP Create wltp_ref timeseries (in m/s) in the MATLAB base workspace.
%
% Usage:
%   setup_wltp()                  % Creates 100 s quick test cycle (matches StopTime=100)
%   setup_wltp('quick_100s')      % Same: urban -> highway (131.3 km/h) -> regen stop in 100 s
%   setup_wltp('full_1800s')      % 1800 s 4-phase WLTP Class 3b-style cycle (sets StopTime=1800)
%   setup_wltp('csv', 'path.csv') % Load official WLTP [time_s, speed_kmh] CSV (1 header row ok)

if nargin < 1 || isempty(mode)
    mode = 'quick_100s';
end

switch lower(mode)
    case 'csv'
        if nargin < 2 || ~isfile(csvPath)
            error('CSV file not found: %s', csvPath);
        end
        data = readmatrix(csvPath);
        t = data(:, 1);
        v_mps = data(:, 2) / 3.6; % assumes km/h in column 2

    case 'quick_100s'
        % Condensed 100 s EV traction validation cycle (km/h -> m/s):
        % Urban stop-and-go -> suburban 80 km/h -> highway 131.3 km/h (FW) -> regen stop
        bp_t = [0, 5, 12, 20, 26, 30, 35, 45, 55, 62, 74, 82, 92, 97, 100]';
        bp_kmh = [0, 0, 50, 50, 0, 0, 80, 80, 131.3, 131.3, 70, 70, 0, 0, 0]';
        t = (0:0.5:100)';
        v_mps = interp1(bp_t, bp_kmh, t, 'linear') / 3.6;

    case 'full_1800s'
        % Synthetic 1800 s 4-phase WLTP Class 3b-representative drive cycle
        % Phases: Low (0-589s, max 56.5 km/h), Medium (589-1022s, max 76.6 km/h),
        %         High (1022-1477s, max 97.4 km/h), Extra-High (1477-1800s, max 131.3 km/h)
        t = (0:1:1800)';

        % Phase 1: Low (0 - 589 s)
        p1_t = [0 12 25 40 52 70 85 115 135 150 180 205 240 265 300 320 355 390 420 450 485 520 555 589];
        p1_v = [0  0 35 35  0  0 48  48  15  15  56.5 56.5 0  0  45  45  20  52  52   0  40  40   0   0];
        % Phase 2: Medium (589 - 1022 s)
        p2_t = [589 605 630 670 700 735 775 815 855 895 935 975 1005 1022];
        p2_v = [  0   0 60  60  25  76.6 76.6 45  70  70  20  55    0    0];
        % Phase 3: High (1022 - 1477 s)
        p3_t = [1022 1035 1065 1110 1155 1200 1255 1300 1355 1405 1445 1477];
        p3_v = [   0    0  75   75   50   97.4 97.4  65   90   90    0    0];
        % Phase 4: Extra-High (1477 - 1800 s)
        p4_t = [1477 1490 1530 1575 1620 1675 1720 1765 1788 1800];
        p4_v = [   0    0  95   95  131.3 131.3 110 80    0    0];

        all_t = [p1_t(1:end-1), p2_t(1:end-1), p3_t(1:end-1), p4_t]';
        all_v = [p1_v(1:end-1), p2_v(1:end-1), p3_v(1:end-1), p4_v]';
        v_mps = interp1(all_t, all_v, t, 'linear') / 3.6;

    otherwise
        error('Unknown mode "%s". Use ''quick_100s'', ''full_1800s'', or ''csv''.', mode);
end

wltp_ref = timeseries(v_mps, t);
wltp_ref.Name = 'WLTP_Speed_Reference_mps';
assignin('base', 'wltp_ref', wltp_ref);

if bdIsLoaded('FOC_EV_Traction_WLTP')
    set_param('FOC_EV_Traction_WLTP', 'StopTime', num2str(t(end)));
end

fprintf('Assigned wltp_ref to base workspace (%s): T=[%.1f, %.1f] s, Vmax=%.2f m/s (%.1f km/h)\n', ...
    mode, t(1), t(end), max(v_mps), max(v_mps)*3.6);
end
