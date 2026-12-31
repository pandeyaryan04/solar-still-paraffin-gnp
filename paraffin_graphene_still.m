function results = paraffin_graphene_still()
% PARAFFIN_GRAPHENE_STILL  Double-slope solar still with a paraffin + graphene
% nanoplatelet (GNP) storage layer at 1, 3 and 5 wt%, compared with a still
% without PCM and a still with pure paraffin.
%
% TME 446 Applications of Solar Energy - open project.
% Based on the course-provided model dsss_pcm_nanopcm_10h.m: same still,
% same heat- and mass-transfer equations and the same solver settings.
% The changes are listed under CHANGES FROM THE BASE MODEL.
%
% HOW TO RUN (MATLAB or GNU Octave, no toolboxes needed)
%   1. Put this file, weather_summer.csv and weather_winter.csv in one folder.
%   2. Make that folder the current folder.
%   3. Type:  results = paraffin_graphene_still;
%   A full run takes 90 to 110 minutes in GNU Octave (about 22 minutes with
%   p.runOptimisation = false). Results are written to the folder "outputs":
%     1_base          two selected days, all cases, 09:00-19:00 and 24 h
%     2_sensitivity   one-at-a-time parameter changes on the summer day
%     3_low_melt      same runs with a lower-melting paraffin (42-46 C)
%     4_three_days    three consecutive days, 72 h continuous runs
%     5_optimisation  water depth sweep, PCM mass sweep and optimum PCM mass
%
% CHANGES FROM THE BASE MODEL
%   - Storage cases: no PCM, pure paraffin, paraffin + 1/3/5 wt% GNP.
%   - Composite conductivity follows the measured linear trend of Kim and
%     Drzal (2009): 0.26 to 0.80 W/(m K) between 0 and 7 wt%, applied as a
%     ratio to the base paraffin conductivity. Maxwell's spherical-particle
%     formula is reported for comparison.
%   - Hourly ambient temperature and wind speed are real data (ERA5
%     reanalysis, downloaded from Open-Meteo). The external convection
%     coefficient follows the hourly wind speed.
%   - Each case runs for 24 h (09:00 to 09:00) or 72 h; results are reported
%     for 09:00-19:00 and for the whole run.
%   - Initial temperatures equal the ambient temperature at 09:00.
%   - Added outputs: energy breakdown and efficiency, PCM melting and
%     freezing behaviour, sunshine/after-sunset split, radiation check.
%   - Energy-balance and time-step checks run automatically.
%   - Optimum water depth and PCM mass (run set 5). The optimum PCM mass is
%     the mass that gives the most distillate after sunset. GNP is compared
%     in two ways: at the optimum mass of pure paraffin, and at the optimum
%     mass of each GNP content. The largest mass that still melts completely
%     on the day is also reported.
%
% MAIN ASSUMPTIONS (full list in the report)
%   Paraffin base properties, still geometry, optical and heat-transfer
%   coefficients are the base-model values. Radiation is calculated for a
%   clear sky (Hottel). GNP density 2200 kg/m3, specific heat 710 J/(kg K).
%   Latent heat reduced by mass dilution only; melting range unchanged.
%   Equal storage mass (5.577 kg) in every PCM case. 10 m wind speed used
%   directly in h = 5.7 + 3.8 v.

p = defaultParameters();
cs = caseDefinitions(p);
dirs = makeFolders(p.outputDirectory);
results.parameters = p; results.caseNames = cs.names;

%% Composite properties table
results.properties = propertiesTable(p,cs,dirs.base);

%% 1. Base runs: one summer and one winter day
for d = 1:2
    W = readOpenMeteo(p.weatherFiles{d});
    [dayDate,selTable] = chooseDays(W,p,1,p.chosenDates{d});
    writeCSV(fullfile(dirs.base,sprintf('%s_day_selection.csv',lower(p.seasonNames{d}))), ...
        'Year,Month,Day,ERA5_GHI_kWh_m2,ClearSky_GHI_kWh_m2,Clearness,Mean_cloud_pct_09_17', ...
        selTable);
    q = dayParameters(p,W,dayDate,p.runHours);
    tag = sprintf('%s_%04d_%02d_%02d',lower(p.seasonNames{d}),dayDate);
    fprintf('\n=============== %s day: %04d-%02d-%02d (day number %d) ===============\n', ...
        p.seasonNames{d},dayDate,q.dayNumber);
    R = runAllCases(q,cs,p);
    R.date = dayDate; R.tag = tag; R.season = p.seasonNames{d};
    R = baseOutputs(R,q,cs,p,dirs.base,W);
    results.(lower(p.seasonNames{d})) = R;
    seasonQ{d} = q; %#ok<AGROW>
    seasonW{d} = W; %#ok<AGROW>
end
summaryFigure(results,p,cs,dirs.base);

%% 2. Sensitivity runs on the summer day
results.sensitivity = sensitivityRuns(seasonQ{1},cs,p,dirs.sens,results.summer);

%% 3. Lower-melting paraffin, both days
results.lowMelt = lowMeltRuns(seasonQ,cs,p,dirs.low,results);

%% 4. Three consecutive days (72 h), both seasons
results.threeDays = threeDayRuns(seasonW,cs,p,dirs.three);

%% 5. Optimum water depth and PCM mass
if p.runOptimisation
    results.optimisation = optimisationRuns(seasonQ,cs,p,dirs.opt);
end

save(fullfile(p.outputDirectory,'results.mat'),'results','-v7');
fprintf('\nAll outputs saved in: %s\n',p.outputDirectory);
end

%% =====================================================================
%  SET-UP
%% =====================================================================
function p = defaultParameters()
p.latitude = 29.02; p.longitude = 79.49;        % Pantnagar
p.standardMeridian = 82.5;                      % IST (UTC+5:30)
p.elevationKm = 0.244;
p.weatherFiles = {'weather_summer.csv','weather_winter.csv'};
p.seasonNames  = {'Summer','Winter'};
p.chosenDates  = {[],[]};   % [] = clearest day; or give [yyyy mm dd]
p.startHour = 9; p.dayEndHour = 19; p.runHours = 24;

% Still geometry and materials (base-model values)
p.length = 1.0; p.width = 0.6; p.depth = 0.01; p.glassTilt = 29;
p.basinThickness = 0.002; p.glassThickness = 0.003;
p.rhoWater = 1000; p.cpWater = 4180;
p.rhoBasin = 2700; p.cpBasin = 900;
p.rhoGlass = 2500; p.cpGlass = 750;
p.glassAbsorptance = 0.05; p.glassTransmittance = 0.85;
p.waterAbsorbedFraction = 0.10; p.basinAbsorptance = 0.90;
p.hBasinWater = 100; p.hBasinPCMContact = 100;
p.sideConductance = 0.5;
p.kInsulation = 0.0343; p.insulationThickness = 0.05;
p.effectiveWaterGlassEmissivity = 0.82; p.glassEmissivity = 0.88;
p.sigma = 5.670374419e-8; p.solarConstant = 1367;
p.skyDepression = 10;                           % sky = ambient - 10 K
p.windFactor = 1;                               % multiplies measured wind

% Storage material
p.storageMass = 5.577;                          % kg in every PCM case
p.rhoParaffin = 800; p.cpParaffin = 2000;
p.kParaffin = 0.20; p.latentParaffin = 200000;
p.solidusC = 52; p.liquidusC = 60;
p.rhoGNP = 2200; p.cpGNP = 710; p.kGNP = 3000;  % kGNP only for Maxwell
p.kRatioAt7wt = 0.80/0.26;                      % Kim and Drzal (2009)
p.gnpFractions = [0.01 0.03 0.05];

% Lower-melting paraffin used in run set 3
p.lowSolidusC = 42; p.lowLiquidusC = 46;

% Run set 5: optimum water depth and PCM mass
p.runOptimisation = true;                       % false skips run set 5
p.optDepthsAll = [0.005 0.01 0.02 0.03 0.04 0.05];  % m, all cases
p.optDepths = [0.01 0.03 0.05];                 % m, PCM mass sweep
p.optMasses = [0.5 1 2 3 4 5.577 7 9 12 15];    % kg, summer day
p.optMassesWinter = [0.5 1 2 3 4 5.577];        % kg, winter day, 1 cm
p.optHalvings = 4;                              % interval halvings
p.optStep = 0.5;                                % kg, step of the optimum search

% Solver
p.relTol = 1e-8; p.absTol = 1e-8; p.maxStep = 60; p.outputStep = 60;
p.outputDirectory = fullfile(pwd,'outputs');
p = derived(p);
end

function p = derived(p)
p.area = p.length*p.width;
p.glassAreaEach = p.area/(2*cosd(p.glassTilt));
p.waterMass = p.rhoWater*p.area*p.depth;
p.basinMass = p.rhoBasin*p.area*p.basinThickness;
p.glassMassEach = p.rhoGlass*p.glassAreaEach*p.glassThickness;
p.bottomConductance = p.kInsulation*p.area/p.insulationThickness;
p.skyView = (1+cosd(p.glassTilt))/2;
z = p.elevationKm;
p.a0 = 0.4237-0.00821*(6-z)^2;
p.a1 = 0.5055+0.00595*(6.5-z)^2;
p.kAtmosphere = 0.2711+0.01858*(2.5-z)^2;
end

function cs = caseDefinitions(p)
cs.names = {'Without PCM','Pure paraffin','Paraffin + 1 wt% GNP', ...
    'Paraffin + 3 wt% GNP','Paraffin + 5 wt% GNP'};
cs.short = {'NoPCM','Paraffin','GNP1','GNP3','GNP5'};
cs.label = {'No PCM','Paraffin','1 wt% GNP','3 wt% GNP','5 wt% GNP'};
cs.tick = {'No PCM','0%','1%','3%','5%'};
cs.fractions = [0 0 p.gnpFractions];
cs.useStorage = [false true true true true];
cs.n = numel(cs.names);
end

function dirs = makeFolders(root)
dirs.base = fullfile(root,'1_base');
dirs.sens = fullfile(root,'2_sensitivity');
dirs.low = fullfile(root,'3_low_melt');
dirs.three = fullfile(root,'4_three_days');
dirs.opt = fullfile(root,'5_optimisation');
f = {root,dirs.base,dirs.sens,dirs.low,dirs.three,dirs.opt};
for i = 1:numel(f), if ~exist(f{i},'dir'), mkdir(f{i}); end, end
end

function q = dayParameters(p,W,dayDate,runHours)
q = p;
q.date = dayDate;
q.dayNumber = datenum(dayDate(1),dayDate(2),dayDate(3)) - datenum(dayDate(1),1,0);
q.runHours = runHours;
q.weather = weatherWindow(W,dayDate,p.startHour,runHours);
end

%% =====================================================================
%  MATERIAL PROPERTIES
%% =====================================================================
function c = compositeProperties(w,p,kModel)
% Mixture properties of paraffin + GNP at mass fraction w.
c.massFraction = w;
c.density = 1/((1-w)/p.rhoParaffin + w/p.rhoGNP);
c.volumeFraction = (w/p.rhoGNP)/((1-w)/p.rhoParaffin + w/p.rhoGNP);
c.cp = (1-w)*p.cpParaffin + w*p.cpGNP;
c.latent = (1-w)*p.latentParaffin;          % mass dilution
c.solidusC = p.solidusC; c.liquidusC = p.liquidusC;
kp = p.kParaffin;
if strcmpi(kModel,'maxwell')
    v = c.volumeFraction; kn = p.kGNP;
    c.conductivity = kp*(kn+2*kp+2*v*(kn-kp))/(kn+2*kp-v*(kn-kp));
else
    c.conductivity = kp*(1 + (p.kRatioAt7wt-1)*w/0.07);
end
c = updateConductance(c,p);
c.useStorage = true;
end

function c = updateConductance(c,p)
c.layerThickness = p.storageMass/(c.density*p.area);
c.conductance = 1/(1/(p.hBasinPCMContact*p.area) + ...
    c.layerThickness/(2*c.conductivity*p.area));
end

function c = caseProperties(j,cs,p)
c = compositeProperties(cs.fractions(j),p,'measured');
c.useStorage = cs.useStorage(j);
end

function T = propertiesTable(p,cs,folder)
T = zeros(cs.n-1,10);
for j = 2:cs.n
    c = compositeProperties(cs.fractions(j),p,'measured');
    cm = compositeProperties(cs.fractions(j),p,'maxwell');
    T(j-1,:) = [100*cs.fractions(j) 100*c.volumeFraction c.density c.cp ...
        c.conductivity cm.conductivity c.latent/1000 1000*c.layerThickness ...
        c.conductance cm.conductance];
end
writeCSV(fullfile(folder,'composite_properties.csv'), ...
    ['GNP_wt_pct,GNP_vol_pct,Density_kg_m3,Cp_J_kgK,k_measured_W_mK,' ...
     'k_Maxwell_W_mK,Latent_kJ_kg,Layer_thickness_mm,Kbp_measured_W_K,' ...
     'Kbp_Maxwell_W_K'],T);
fprintf('\nCOMPOSITE PROPERTIES (melting range %g-%g C in all cases)\n',p.solidusC,p.liquidusC);
fprintf(' wt%%   vol%%   rho    cp     k(meas) k(Maxw) L(kJ/kg) layer(mm) Kbp(W/K)\n');
fprintf('%4.0f %6.3f %6.1f %6.1f %7.4f %7.4f %8.1f %8.2f %8.2f\n',T(:,1:9)');
end

function H = enthalpyFromTemperature(T,c)
f = max(0,min(1,(T-c.solidusC)/(c.liquidusC-c.solidusC)));
H = c.cp*T + c.latent*f;                    % reference 0 C
end

function [T,f] = temperatureFromEnthalpy(H,c)
Hs = c.cp*c.solidusC; Hl = c.cp*c.liquidusC + c.latent;
T = zeros(size(H)); solid = H<=Hs; liquid = H>=Hl; mushy = ~solid & ~liquid;
T(solid) = H(solid)/c.cp;
T(liquid) = (H(liquid)-c.latent)/c.cp;
T(mushy) = c.solidusC + (H(mushy)-Hs)/(c.cp + c.latent/(c.liquidusC-c.solidusC));
f = max(0,min(1,(T-c.solidusC)/(c.liquidusC-c.solidusC)));
end

%% =====================================================================
%  MODEL EQUATIONS
%% =====================================================================
function [dydt,Q] = energyBalances(t,y,p,c)
% States: basin C, water C, glass C, PCM enthalpy J/kg, distillate kg.
Tb = y(1); Tw = y(2); Tg = y(3);
hour = p.startHour + t/3600;
hw = min(max(hour,p.weather.h(1)),p.weather.h(end));
Ta = interp1(p.weather.h,p.weather.T,hw);
v  = p.windFactor*interp1(p.weather.h,p.weather.v,hw);
G  = solarRadiation(hour,p);
Qg = p.glassAbsorptance*p.area*G;
Qw = p.glassTransmittance*p.waterAbsorbedFraction*p.area*G;
Qb = p.glassTransmittance*(1-p.waterAbsorbedFraction)*p.basinAbsorptance*p.area*G;
Pw = exp(25.317-5144/(Tw+273.15)); Pg = exp(25.317-5144/(Tg+273.15));
D = Tw-Tg + (Pw-Pg)*(Tw+273.15)/(268900-Pw);
hc = 0.884*abs(D)^(1/3);                    % Dunkle (|D| as in base model)
Qc = p.area*hc*(Tw-Tg);
Qe = 0.016273*p.area*hc*max(Pw-Pg,0);
Qr = p.effectiveWaterGlassEmissivity*p.sigma*p.area*((Tw+273.15)^4-(Tg+273.15)^4);
Qbw = p.hBasinWater*p.area*(Tb-Tw);
Qside = p.sideConductance*(Tb-Ta);
if c.useStorage
    Tp = temperatureFromEnthalpy(y(4),c);
    Qbp = c.conductance*(Tb-Tp);
    Qbot = p.bottomConductance*(Tp-Ta);
    dH = (Qbp-Qbot)/p.storageMass;
    dTb = (Qb-Qbw-Qbp-Qside)/(p.basinMass*p.cpBasin);
else
    Qbp = 0; dH = 0;
    Qbot = p.bottomConductance*(Tb-Ta);     % insulation directly under basin
    dTb = (Qb-Qbw-Qside-Qbot)/(p.basinMass*p.cpBasin);
end
hga = 5.7 + 3.8*v;
Tsky = Ta - p.skyDepression;
QextConv = 2*p.glassAreaEach*hga*(Tg-Ta);
QextRad = 2*p.glassAreaEach*p.glassEmissivity*p.sigma*( ...
    p.skyView*((Tg+273.15)^4-(Tsky+273.15)^4) + ...
    (1-p.skyView)*((Tg+273.15)^4-(Ta+273.15)^4));
hfg = 2.501e6 - 2360*Tw;
mdot = Qe/hfg;
Qfeed = mdot*p.cpWater*(Ta-Tw);
dydt = [dTb; ...
    (Qw+Qbw-Qc-Qr-Qe+Qfeed)/(p.waterMass*p.cpWater); ...
    (Qg+Qc+Qr+Qe-QextConv-QextRad)/(2*p.glassMassEach*p.cpGlass); dH; mdot];
if nargout>1
    Q = [p.area*G, Qg+Qw+Qb, Qe, Qc, Qr, QextConv, QextRad, Qside, Qbot, ...
        Qfeed, Qbp, Ta];
end
end

function S = simulateCase(q,c)
% Integrates one case and evaluates all heat flows at the output times.
endSec = q.runHours*3600;
tout = (0:q.outputStep:endSec)';
opts = odeset('RelTol',q.relTol,'AbsTol',q.absTol,'MaxStep',q.maxStep,'InitialStep',1);
T0 = interp1(q.weather.h,q.weather.T,q.startHour);
y0 = [T0;T0;T0;enthalpyFromTemperature(T0,c);0];
[t,y] = ode15s(@(t,y) energyBalances(t,y,q,c),tout,y0,opts);
assert(all(isfinite(y(:))),'Nonfinite state encountered.');
S.t = t; S.h = q.startHour + t/3600; S.y = y;
S.Tb = y(:,1); S.Tw = y(:,2); S.Tg = y(:,3); S.M = y(:,5);
S.Tp = NaN(size(t)); S.fl = NaN(size(t));
if c.useStorage, [S.Tp,S.fl] = temperatureFromEnthalpy(y(:,4),c); end
Qm = zeros(numel(t),12);
for i = 1:numel(t)
    [~,Qm(i,:)] = energyBalances(t(i),y(i,:)',q,c);
end
S.Q = Qm;   % columns: incident, absorbed, evap, conv, rad, glassConv,
            % glassRad, side, bottom, feed, basinToPCM, ambient
E = q.basinMass*q.cpBasin*S.Tb + q.waterMass*q.cpWater*S.Tw + ...
    2*q.glassMassEach*q.cpGlass*S.Tg;
S.Epcm = zeros(size(t));
if c.useStorage, S.Epcm = q.storageMass*(y(:,4)-y(1,4)); end
S.E = E - E(1) + S.Epcm;        % stored energy change, J
S.residualPct = 100*(S.E(end) - trapz(t,Qm(:,2)-Qm(:,6)-Qm(:,7)-Qm(:,8) ...
    -Qm(:,9)+Qm(:,10)))/trapz(t,Qm(:,2));
end

function R = runAllCases(q,cs,p)
R.S = cell(1,cs.n);
for j = 1:cs.n
    R.S{j} = simulateCase(q,caseProperties(j,cs,q));
end
R.h = R.S{1}.h;
R.yieldDay = cellfun(@(S) interp1(S.h,S.M,p.dayEndHour),R.S)';
R.yieldRun = cellfun(@(S) S.M(end),R.S)';
end

%% =====================================================================
%  SOLAR RADIATION AND WEATHER
%% =====================================================================
function [G,beam,diffuse,altitude,zenith,omega,solarTime] = solarRadiation(hour,p)
% Clear-sky horizontal radiation (Hottel). Hour is counted from 00:00 of
% the first day; hours above 24 belong to the following days.
n = p.dayNumber + floor(hour/24);
clock = mod(hour,24);
delta = 23.45*sind(360*(284+n)/365);
B = 360*(n-81)/364;
E = 9.87*sind(2*B) - 7.53*cosd(B) - 1.5*sind(B);
TC = 4*(p.longitude-p.standardMeridian) + E;
solarTime = clock + TC/60;
omega = 15*(solarTime-12);
mu = sind(p.latitude)*sind(delta) + cosd(p.latitude)*cosd(delta).*cosd(omega);
mu = max(-1,min(1,mu)); zenith = acosd(mu); altitude = 90-zenith;
I0n = p.solarConstant*(1+0.033*cosd(360*n/365));
if isscalar(I0n), I0n = I0n*ones(size(hour)); end
beam = zeros(size(hour)); diffuse = beam;
day = mu>0;
tau = p.a0 + p.a1*exp(-p.kAtmosphere./mu(day));
beam(day) = I0n(day).*mu(day).*tau;
diffuse(day) = I0n(day).*mu(day).*(0.271-0.294*tau);
G = beam + diffuse;
end

function hs = sunsetClock(p,dayNumber)
delta = 23.45*sind(360*(284+dayNumber)/365);
B = 360*(dayNumber-81)/364;
E = 9.87*sind(2*B) - 7.53*cosd(B) - 1.5*sind(B);
TC = 4*(p.longitude-p.standardMeridian) + E;
ws = acosd(-tand(p.latitude)*tand(delta));
hs = 12 + ws/15 - TC/60;
end

function W = readOpenMeteo(filename)
% Open-Meteo hourly CSV: time, temperature_2m, wind_speed_10m,
% shortwave_radiation, cloud_cover (local time, Asia/Kolkata).
fid = fopen(filename,'r');
if fid<0, error('Cannot open weather file %s',filename); end
line = fgetl(fid);
while ischar(line) && ~strncmp(line,'time',4), line = fgetl(fid); end
if ~ischar(line), fclose(fid); error('No "time" header in %s',filename); end
data = zeros(0,9);
line = fgetl(fid);
while ischar(line)
    if numel(line)>17
        dt = sscanf(line(1:16),'%d-%d-%dT%d:%d');
        vals = sscanf(line(18:end),'%f,%f,%f,%f');
        if numel(dt)==5 && numel(vals)==4, data(end+1,:) = [dt' vals']; end %#ok<AGROW>
    end
    line = fgetl(fid);
end
fclose(fid);
W.year = data(:,1); W.month = data(:,2); W.day = data(:,3); W.hour = data(:,4);
W.T = data(:,6); W.v = data(:,7); W.ghi = data(:,8); W.cloud = data(:,9);
W.datenum = datenum(W.year,W.month,W.day) + W.hour/24;
end

function [best,table] = chooseDays(W,p,nDays,forced)
% Daily table of measured (ERA5) and clear-sky radiation and daytime cloud.
% Picks the start of the clearest block of nDays consecutive days.
days = unique(floor(W.datenum));
days = days(1:end-1);                       % the next morning is needed
table = zeros(numel(days),7);
hh = (0:1/60:24)';
for i = 1:numel(days)
    dv = datevec(days(i));
    q = p; q.dayNumber = days(i) - datenum(dv(1),1,0);
    k = floor(W.datenum)==days(i);
    era5 = sum(W.ghi(k))/1000;
    cs = trapz(hh,solarRadiation(hh,q))/1000;
    kd = k & W.hour>=9 & W.hour<=17;
    table(i,:) = [dv(1:3) era5 cs era5/cs mean(W.cloud(kd))];
end
if ~isempty(forced), best = forced(:)'; return; end
nb = numel(days)-nDays+1;
score = zeros(nb,1);
for i = 1:nb
    rows = i:i+nDays-1;
    score(i) = mean(table(rows,7)) - 1e-3*mean(table(rows,6));
end
[~,i] = min(score);
best = table(i,1:3);
end

function w = weatherWindow(W,dayDate,startHour,runHours)
d0 = datenum(dayDate(1),dayDate(2),dayDate(3));
h = round((W.datenum - d0)*24*1e6)/1e6;
k = h>=startHour-2 & h<=startHour+runHours+2;
w.h = h(k); w.T = W.T(k); w.v = W.v(k); w.ghi = W.ghi(k); w.cloud = W.cloud(k);
end

%% =====================================================================
%  RUN SET 1: BASE OUTPUTS
%% =====================================================================
function R = baseOutputs(R,q,cs,p,folder,W)
tag = R.tag; n = cs.n; h = R.h;
% Radiation: hourly table, one-minute curve, comparison with ERA5
hrs = (p.startHour:p.startHour+q.runHours)';
[G,Gb,Gd,alt,zen,omg,solT] = solarRadiation(hrs,q);
writeCSV(fullfile(folder,[tag '_solar_radiation_hourly.csv']), ...
    ['Clock_IST_h,Hours_from_midnight_day1,Solar_time_h,Hour_angle_deg,' ...
     'Altitude_deg,Zenith_deg,Beam_horizontal_W_m2,Diffuse_horizontal_W_m2,' ...
     'Global_horizontal_W_m2'],[mod(hrs,24) hrs solT omg alt zen Gb Gd G]);
fineH = (0:1/60:24)';
[Gf,Gbf,Gdf] = solarRadiation(fineH,q);
R.radiationCheck = radiationCheck(q,fineH,Gf,W,R.date,folder,tag);
fprintf('Clear-sky radiation %.3f kWh/m2 (ERA5 %.3f); hourly RMSE %.1f W/m2\n', ...
    R.radiationCheck(1),R.radiationCheck(2),R.radiationCheck(5));

% Yields, energy, PCM behaviour, sunshine/after-sunset split
sunset = sunsetClock(q,q.dayNumber);
energyDay = zeros(n,12); energyRun = energyDay; pcm = NaN(n,9); split = zeros(n,4);
for j = 1:n
    S = R.S{j};
    energyDay(j,:) = energyTable(S,p.startHour,p.dayEndHour);
    energyRun(j,:) = energyTable(S,p.startHour,p.startHour+q.runHours);
    if cs.useStorage(j), pcm(j,:) = pcmBehaviour(S); end
    Ms = interp1(S.h,S.M,sunset);
    split(j,:) = [Ms S.M(end)-Ms 100*Ms/S.M(end) 100*(S.M(end)-Ms)/S.M(end)];
end
R.energyDay = energyDay; R.energyRun = energyRun; R.pcm = pcm; R.split = split;
R.sunsetClock = sunset;
R.residualPct = cellfun(@(S) S.residualPct,R.S)';

% Time-step check (5 wt%, max step 15 s) and Maxwell conductivity
qf = q; qf.maxStep = q.maxStep/4;
Sf = simulateCase(qf,caseProperties(n,cs,q));
R.stepCheckPct = 100*(Sf.M(end)/R.yieldRun(n)-1);
cm = compositeProperties(cs.fractions(n),q,'maxwell');
Sm = simulateCase(q,cm);
R.maxwell5 = [interp1(Sm.h,Sm.M,p.dayEndHour) Sm.M(end)];

% Console summary
fprintf('Configuration               09-19 kg  24 h kg  kg/m2/day  Efficiency 24 h  Melt start  Full melt  Frozen\n');
for j = 1:n
    fprintf('%-26s %8.4f %8.4f %9.3f %12.1f %%   %9s %10s %8s\n',cs.names{j}, ...
        R.yieldDay(j),R.yieldRun(j),R.yieldRun(j)/p.area,energyRun(j,12), ...
        clockText(pcm(j,1)),clockText(pcm(j,2)),clockText(pcm(j,3)));
end
fprintf('Sunset %s. Energy-balance residual max %.1e %% of absorbed. Step check %.4f %%. Maxwell 5 wt%%: %.4f / %.4f kg\n', ...
    clockText(sunset),max(abs(R.residualPct)),R.stepCheckPct,R.maxwell5);

% CSV exports
y1 = R.yieldDay; y2 = R.yieldRun;
writeCSV(fullfile(folder,[tag '_yield_summary.csv']), ...
    ['Case_no,GNP_wt_pct,Has_PCM,Distillate_09_19_kg,Distillate_24h_kg,Distillate_24h_kg_m2,' ...
     'Change_09_19_vs_noPCM_pct,Change_24h_vs_noPCM_pct,Change_09_19_vs_paraffin_pct,' ...
     'Change_24h_vs_paraffin_pct,Peak_water_C,Efficiency_09_19_pct,Efficiency_24h_pct,' ...
     'Energy_residual_pct'], ...
    [(1:n)' 100*cs.fractions' double(cs.useStorage') y1 y2 y2/p.area ...
     100*(y1/y1(1)-1) 100*(y2/y2(1)-1) 100*(y1/y1(2)-1) 100*(y2/y2(2)-1) ...
     cellfun(@(S) max(S.Tw),R.S)' energyDay(:,12) energyRun(:,12) R.residualPct]);
eHead = ['Case_no,Incident_kWh,Absorbed_kWh,Evaporation_kWh,Glass_convection_loss_kWh,' ...
    'Glass_radiation_loss_kWh,Side_loss_kWh,Bottom_loss_kWh,Feed_water_kWh,' ...
    'Stored_change_kWh,PCM_stored_change_kWh,Residual_kWh,Efficiency_pct'];
writeCSV(fullfile(folder,[tag '_energy_09_19.csv']),eHead,[(1:n)' energyDay(:,1:11) energyDay(:,12)]);
writeCSV(fullfile(folder,[tag '_energy_24h.csv']),eHead,[(1:n)' energyRun(:,1:11) energyRun(:,12)]);
writeCSV(fullfile(folder,[tag '_pcm_behaviour.csv']), ...
    ['Case_no,Melt_start_clock_h,Full_melt_clock_h,Fully_frozen_clock_h,Hours_fully_liquid,' ...
     'Peak_PCM_C,Max_stored_kWh,Max_charging_W,Max_discharging_W,Max_liquid_fraction'], ...
    [(2:n)' pcm(2:n,1:8) cellfun(@(S) max(S.fl),R.S(2:n))']);
writeCSV(fullfile(folder,[tag '_sunshine_vs_after_sunset.csv']), ...
    'Case_no,Distillate_to_sunset_kg,Distillate_after_sunset_kg,To_sunset_pct,After_sunset_pct', ...
    [(1:n)' split]);
hourEdges = (p.startHour:p.startHour+q.runHours)';
hourly = zeros(numel(hourEdges)-1,n);
for j = 1:n, hourly(:,j) = diff(interp1(R.S{j}.h,R.S{j}.M,hourEdges)); end
R.hourly = hourly;
writeCSV(fullfile(folder,[tag '_hourly_yield.csv']), ...
    'Start_h,End_h,NoPCM_mL,Paraffin_mL,GNP1_mL,GNP3_mL,GNP5_mL', ...
    [mod(hourEdges(1:end-1),24) mod(hourEdges(2:end),24) 1000*hourly]);
Ta = R.S{1}.Q(:,12); Gs = R.S{1}.Q(:,1)/p.area;
TS = [h mod(h,24) Gs Ta];
names = 'Hours_from_midnight_day1,Clock_IST_h,GHI_W_m2,Ambient_C';
fld = {'Tw','Tg','Tb','Tp','fl','M'};
lab = {'Water','Glass','Basin','PCM','LiqFrac','Cum'};
for f = 1:numel(fld)
    for j = 1:n
        if any(strcmp(fld{f},{'Tp','fl'})) && ~cs.useStorage(j), continue; end
        TS = [TS R.S{j}.(fld{f})]; %#ok<AGROW>
        names = [names ',' lab{f} '_' cs.short{j}]; %#ok<AGROW>
    end
end
writeCSV(fullfile(folder,[tag '_time_series.csv']),names,TS);

% Figures
ttl = sprintf('%s day, %04d-%02d-%02d, Pantnagar',R.season,R.date);
figRadiation(folder,tag,ttl,fineH,Gf,Gbf,Gdf,q);
figLines(folder,[tag '_fig2_water_temperature'],R,cs,p,q,'Tw',1:n,'Basin water temperature (C)',['Water temperature - ' ttl],true);
figPCM(folder,tag,ttl,R,cs,p,q);
figLines(folder,[tag '_fig4_cumulative_productivity'],R,cs,p,q,'M',1:n,'Cumulative distillate (kg per still)',['Productivity - ' ttl],false);
figHourly(folder,tag,ttl,hourEdges,hourly,cs,p,q);
figEnergy(folder,tag,ttl,energyRun,cs);
figGlassBasin(folder,tag,ttl,R,cs,p,q);
figPCMEnergy(folder,tag,ttl,R,cs,p,q);
figSplit(folder,tag,ttl,split,cs,sunset);
end

function e = energyTable(S,h1,h2)
% Time-integrated heat flows (kWh per still) between clock hours h1 and h2.
k = S.h>=h1-1e-9 & S.h<=h2+1e-9;
t = S.t(k); Q = S.Q(k,:);
I = @(col) trapz(t,Q(:,col))/3.6e6;
dE = (S.E(find(k,1,'last')) - S.E(find(k,1,'first')))/3.6e6;
dP = (S.Epcm(find(k,1,'last')) - S.Epcm(find(k,1,'first')))/3.6e6;
inc = I(1); abs_ = I(2); ev = I(3);
gc = I(6); gr = I(7); sd = I(8); bt = I(9); fd = I(10);
res = abs_ - gc - gr - sd - bt + fd - dE;
e = [inc abs_ ev gc gr sd bt fd dE dP res 100*ev/inc];
end

function b = pcmBehaviour(S)
% Melt start, full melt, refrozen (clock hours), hours fully liquid,
% peak temperature, maximum stored energy, charging/discharging power.
fl = S.fl; h = S.h;
i1 = find(fl>0.001,1); i2 = find(fl>0.999,1);
b = NaN(1,9);
if ~isempty(i1)
    b(1) = mod(h(i1),24);
    i3 = find(fl(i1:end)<0.001,1) + i1 - 1;
    if ~isempty(i3), b(3) = mod(h(i3),24); end
end
if ~isempty(i2), b(2) = mod(h(i2),24); end
b(4) = sum(fl>0.999)*(h(2)-h(1));
b(5) = max(S.Tp);
b(6) = max(S.Epcm)/3.6e6;
b(7) = max(S.Q(:,11)); b(8) = -min(S.Q(:,11));
b(9) = max(fl);
end

function r = radiationCheck(q,fineH,Gf,W,dayDate,folder,tag)
% Calculated clear-sky vs ERA5 hourly mean radiation for the selected day.
d0 = datenum(dayDate(1),dayDate(2),dayDate(3));
k = floor(W.datenum)==d0;
hrE = W.hour(k); gE = W.ghi(k);
gC = zeros(size(hrE));
for i = 1:numel(hrE)                        % ERA5 value = mean of previous hour
    m = fineH>=hrE(i)-1 & fineH<=hrE(i);
    if hrE(i)>0, gC(i) = trapz(fineH(m),Gf(m)); end
end
day = gE>0 | gC>0;
calcDaily = trapz(fineH,Gf)/1000; eraDaily = sum(gE)/1000;
err = gC(day)-gE(day);
r = [calcDaily eraDaily 100*(calcDaily/eraDaily-1) mean(err) sqrt(mean(err.^2)) ...
    max(Gf) max(gE) mean(W.cloud(k & W.hour>=9 & W.hour<=17))];
writeCSV(fullfile(folder,[tag '_radiation_check.csv']), ...
    ['Calculated_daily_kWh_m2,ERA5_daily_kWh_m2,Difference_pct,Hourly_mean_bias_W_m2,' ...
     'Hourly_RMSE_W_m2,Calculated_peak_W_m2,ERA5_peak_hourly_mean_W_m2,Mean_cloud_09_17_pct'],r);
writeCSV(fullfile(folder,[tag '_radiation_hourly_comparison.csv']), ...
    'Hour_ending_IST,Calculated_hourly_mean_W_m2,ERA5_hourly_mean_W_m2',[hrE gC gE]);
end

%% =====================================================================
%  RUN SET 2: SENSITIVITY
%% =====================================================================
function out = sensitivityRuns(q0,cs,p,folder,base)
fprintf('\n=============== Sensitivity runs (summer day) ===============\n');
sel = [1 2 cs.n];                           % no PCM, paraffin, 5 wt%
% Depth sweep
depths = [0.005 0.01 0.02 0.03 0.05];
D = zeros(numel(depths),2*numel(sel));
for i = 1:numel(depths)
    q = q0; q.depth = depths(i); q = derived(q);
    for s = 1:numel(sel)
        S = simulateCase(q,caseProperties(sel(s),cs,q));
        D(i,2*s-1) = interp1(S.h,S.M,p.dayEndHour); D(i,2*s) = S.M(end);
    end
    fprintf('Depth %4.1f cm: 24 h no PCM %.3f, paraffin %.3f, 5 wt%% %.3f kg\n', ...
        100*depths(i),D(i,2),D(i,4),D(i,6));
end
writeCSV(fullfile(folder,'depth_sweep.csv'), ...
    ['Water_depth_cm,Distillate_NoPCM_09_19_kg,Distillate_NoPCM_24h_kg,' ...
     'Distillate_Paraffin_09_19_kg,Distillate_Paraffin_24h_kg,' ...
     'Distillate_GNP5_09_19_kg,Distillate_GNP5_24h_kg,PCM_effect_24h_pct,GNP5_vs_paraffin_24h_pct'], ...
    [100*depths' D 100*(D(:,6)./D(:,2)-1) 100*(D(:,6)./D(:,4)-1)]);
out.depthSweep = [100*depths' D];
figDepth(folder,out.depthSweep);

% One-at-a-time changes (tornado)
names = {'Water depth (0.5 / 3 cm)','PCM mass (x0.5 / x2)', ...
    'Basin-PCM contact h (50 / 200 W/m2K)','Wind speed (x0.5 / x1.5)', ...
    'Sky temperature (Ta-5 / Ta-15 K)','GNP conductivity (Maxwell / high data)', ...
    'Basin-water h (50 / 200 W/m2K)'};
nP = numel(names);
T = zeros(nP,8);   % [low: noPCM paraffin GNP5, high: same, effect low, effect high]
for k = 1:nP
    for lev = 1:2
        q = q0;
        switch k
            case 1, v = [0.005 0.03]; q.depth = v(lev);
            case 2, v = [0.5 2]; q.storageMass = p.storageMass*v(lev);
            case 3, v = [50 200]; q.hBasinPCMContact = v(lev);
            case 4, v = [0.5 1.5]; q.windFactor = v(lev);
            case 5, v = [5 15]; q.skyDepression = v(lev);
            case 6
            case 7, v = [50 200]; q.hBasinWater = v(lev);
        end
        q = derived(q);
        for s = 1:3
            c = caseProperties(sel(s),cs,q);
            if k==6 && s==3
                if lev==1
                    c = compositeProperties(cs.fractions(cs.n),q,'maxwell');
                else
                    % Tselepi et al. (2022): +250% at 6 wt% -> linear at 5 wt%
                    c.conductivity = q.kParaffin*(1+2.5*cs.fractions(cs.n)/0.06);
                    c = updateConductance(c,q);
                end
            end
            S = simulateCase(q,c);
            T(k,3*(lev-1)+s) = S.M(end);
        end
    end
    fprintf('%-42s 5 wt%% 24 h: %.3f / %.3f kg\n',names{k},T(k,3),T(k,6));
end
b = base.yieldRun(sel)';
T(:,7) = 100*(T(:,3)./T(:,1)-1); T(:,8) = 100*(T(:,6)./T(:,4)-1);
out.tornado = T; out.tornadoNames = names; out.baseYield = b;
fid = fopen(fullfile(folder,'one_at_a_time.csv'),'w');
fprintf(fid,['Parameter,Distillate_24h_Low_NoPCM_kg,Distillate_24h_Low_Paraffin_kg,' ...
    'Distillate_24h_Low_GNP5_kg,Distillate_24h_High_NoPCM_kg,' ...
    'Distillate_24h_High_Paraffin_kg,Distillate_24h_High_GNP5_kg,Low_GNP5_vs_NoPCM_pct,High_GNP5_vs_NoPCM_pct,' ...
    'Low_GNP5_change_from_base_pct,High_GNP5_change_from_base_pct\n']);
for k = 1:nP
    fprintf(fid,'"%s",%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.4f,%.4f,%.4f,%.4f\n',names{k}, ...
        T(k,1:6),T(k,7:8),100*(T(k,3)/b(3)-1),100*(T(k,6)/b(3)-1));
end
fprintf(fid,'"Base case",%.6f,%.6f,%.6f,,,,%.4f,,,\n',b,100*(b(3)/b(1)-1));
fclose(fid);
figTornado(folder,names,100*(T(:,3)/b(3)-1),100*(T(:,6)/b(3)-1));
end

%% =====================================================================
%  RUN SET 3: LOWER-MELTING PARAFFIN
%% =====================================================================
function out = lowMeltRuns(seasonQ,cs,p,folder,results)
fprintf('\n=============== Lower-melting paraffin (%g-%g C) ===============\n', ...
    p.lowSolidusC,p.lowLiquidusC);
tab = zeros(2*cs.n,8);
for d = 1:2
    q = seasonQ{d}; R0 = results.(lower(p.seasonNames{d}));
    Rl.S = cell(1,cs.n);
    for j = 1:cs.n
        c = caseProperties(j,cs,q);
        c.solidusC = p.lowSolidusC; c.liquidusC = p.lowLiquidusC;
        if j==1, S = R0.S{1}; else, S = simulateCase(q,c); end
        Rl.S{j} = S;
        yD = interp1(S.h,S.M,p.dayEndHour); yR = S.M(end);
        row = (d-1)*cs.n + j;
        tab(row,:) = [d j R0.yieldDay(j) R0.yieldRun(j) yD yR max([S.fl;0]) ...
            100*(yR/R0.yieldRun(1)-1)];
    end
    fprintf('%s: 24 h yields (standard -> low-melt): ',p.seasonNames{d});
    fprintf('%s %.3f->%.3f; ',cs.label{2},tab((d-1)*cs.n+2,4),tab((d-1)*cs.n+2,6));
    fprintf('%s %.3f->%.3f\n',cs.label{cs.n},tab(d*cs.n,4),tab(d*cs.n,6));
    Rl.h = R0.h; out.(lower(p.seasonNames{d})) = Rl;
    % Figure: PCM temperature and liquid fraction with the low-melt paraffin
    tag = sprintf('%s_low_melt',lower(p.seasonNames{d}));
    ttl = sprintf('%s day, %04d-%02d-%02d, paraffin %g-%g C',p.seasonNames{d},R0.date, ...
        p.lowSolidusC,p.lowLiquidusC);
    pp = p; pp.solidusC = p.lowSolidusC; pp.liquidusC = p.lowLiquidusC;
    figPCM(folder,tag,ttl,Rl,cs,pp,q);
    figLines(folder,[tag '_cumulative_productivity'],Rl,cs,p,q,'M',1:cs.n, ...
        'Cumulative distillate (kg per still)',['Productivity - ' ttl],false);
end
out.table = tab;
writeCSV(fullfile(folder,'low_melt_comparison.csv'), ...
    ['Season_1summer_2winter,Case_no,Distillate_Standard_09_19_kg,' ...
     'Distillate_Standard_24h_kg,Distillate_LowMelt_09_19_kg,Distillate_LowMelt_24h_kg,' ...
     'LowMelt_max_liquid_fraction,LowMelt_24h_vs_noPCM_pct'],tab);
figLowMelt(folder,tab,cs,p);
end

%% =====================================================================
%  RUN SET 4: THREE CONSECUTIVE DAYS
%% =====================================================================
function out = threeDayRuns(seasonW,cs,p,folder)
fprintf('\n=============== Three consecutive days (72 h) ===============\n');
for d = 1:2
    W = seasonW{d};
    start = chooseDays(W,p,3,[]);
    q = dayParameters(p,W,start,72);
    R = runAllCases(q,cs,p);
    edges = p.startHour + [0 24 48 72];
    daily = zeros(cs.n,3);
    for j = 1:cs.n, daily(j,:) = diff(interp1(R.S{j}.h,R.S{j}.M,edges)); end
    tag = sprintf('%s_%04d_%02d_%02d_3days',lower(p.seasonNames{d}),start);
    fprintf('%s, start %04d-%02d-%02d 09:00:\n',p.seasonNames{d},start);
    for j = 1:cs.n
        fprintf('  %-26s day1 %.3f  day2 %.3f  day3 %.3f  total %.3f kg\n',cs.names{j},daily(j,:),sum(daily(j,:)));
    end
    writeCSV(fullfile(folder,[tag '_daily_yield.csv']), ...
        ['Case_no,Distillate_Day1_kg,Distillate_Day2_kg,Distillate_Day3_kg,Distillate_Total_kg,Day1_vs_noPCM_pct,' ...
         'Day2_vs_noPCM_pct,Day3_vs_noPCM_pct,Total_vs_noPCM_pct'], ...
        [(1:cs.n)' daily sum(daily,2) 100*(daily./repmat(daily(1,:),cs.n,1)-1) ...
         100*(sum(daily,2)/sum(daily(1,:))-1)]);
    ttl = sprintf('%s, 3 days from %04d-%02d-%02d',p.seasonNames{d},start);
    figLines(folder,[tag '_cumulative'],R,cs,p,q,'M',1:cs.n, ...
        'Cumulative distillate (kg per still)',['Productivity - ' ttl],false);
    figPCM(folder,[tag '_pcm'],ttl,R,cs,p,q);
    f = figure('Color','w','Visible','off');
    bar(daily'); grid on; set(gca,'XTickLabel',{'Day 1','Day 2','Day 3'});
    ylabel('Distillate per day, 09:00 to 09:00 (kg)'); title(['Daily yield - ' ttl]);
    legend(cs.label,'Location','southoutside','Orientation','horizontal');
    savePNG(f,fullfile(folder,[tag '_daily_yield.png']));
    R.start = start; R.daily = daily;
    R.S = cellfun(@(S) rmfield(S,'Q'),R.S,'UniformOutput',false);
    out.(lower(p.seasonNames{d})) = R;
end
end

%% =====================================================================
%  RUN SET 5: OPTIMUM WATER DEPTH AND PCM MASS
%% =====================================================================
function out = optimisationRuns(seasonQ,cs,p,folder)
% 5a  24 h distillate of every case for water depths of 0.5 to 5 cm (summer
%     day, base PCM mass).
% 5b  PCM mass sweep at a fixed water depth, repeated at 1, 3 and 5 cm
%     (summer day) and at 1 cm on the winter day. The first row at each depth
%     is the still without PCM, which is the baseline for the change columns.
% 5c  Largest PCM mass that still melts completely (liquid fraction above
%     0.999), found by halving the interval between the last mass in 5b that
%     melts completely and the next one.
% 5d  Optimum PCM mass (summer day): the mass with the most distillate after
%     sunset, to the nearest p.optStep kg, for each GNP content; and 1, 3 and
%     5 wt% GNP at the optimum mass of pure paraffin.
% 5e  Best combination of GNP content and PCM mass at each water depth.
% In every table GNP_wt_pct = -1 marks the still without PCM.
fprintf('\n=============== Optimum water depth and PCM mass ===============\n');
hdr = ['Water_depth_cm,Water_mass_in_basin_kg,GNP_wt_pct,PCM_mass_kg,PCM_layer_thickness_mm,' ...
       'Distillate_09_19_kg,Distillate_24h_kg,Distillate_after_sunset_kg,' ...
       'Max_liquid_fraction,Full_melt_h,Refrozen_h,Peak_PCM_C,Peak_water_C'];
% 5a: depth sweep, all cases
q0 = seasonQ{1};
A = [];
for d = p.optDepthsAll
    for j = 1:cs.n
        A = [A; optRow(q0,cs,p,j,d,p.storageMass)]; %#ok<AGROW>
    end
    fprintf('Water depth %3.1f cm: distillate in 24 h %s kg\n',100*d,sprintf('%.3f ',A(end-cs.n+1:end,7)));
end
writeCSV(fullfile(folder,'depth_sweep_all_cases.csv'),hdr,A);
% 5b and 5c, summer day at three depths, then winter day at 1 cm
O = [];
sets = {1,p.optDepths,p.optMasses,'summer'; 2,0.01,p.optMassesWinter,'winter'};
for s = 1:2
    q0 = seasonQ{sets{s,1}};
    M = [];
    for d = sets{s,2}
        ref = optRow(q0,cs,p,1,d,0);              % still without PCM
        M = [M; ref 0 0]; %#ok<AGROW>
        for j = 2:cs.n
            rows = zeros(0,13);
            for m = sets{s,3}
                rows = [rows; optRow(q0,cs,p,j,d,m)]; %#ok<AGROW>
            end
            M = [M; rows 100*(rows(:,7:8)./repmat(ref(7:8),size(rows,1),1)-1)]; %#ok<AGROW>
            full = rows(:,9) > 0.999;
            k = find(full,1,'last');
            if isempty(k)
                best = NaN(1,13); best(1:3) = rows(1,1:3);
            else
                best = rows(k,:);
                if k < size(rows,1)
                    lo = rows(k,4); hi = rows(k+1,4);
                    for it = 1:p.optHalvings
                        r = optRow(q0,cs,p,j,d,(lo+hi)/2);
                        if r(9) > 0.999, lo = r(4); best = r; else, hi = r(4); end
                    end
                end
            end
            O = [O; s best ref(6:8) 100*(best(7)/ref(7)-1)]; %#ok<AGROW>
            fprintf('%s, water %3.1f cm, %-22s largest fully melted PCM mass %6.3f kg (%5.2f mm): distillate in 24 h %.3f kg\n', ...
                sets{s,4},100*d,cs.names{j},best(4),best(5),best(7));
        end
    end
    writeCSV(fullfile(folder,sprintf('mass_sweep_%s.csv',sets{s,4})), ...
        [hdr ',Change_24h_vs_noPCM_pct,Change_after_sunset_vs_noPCM_pct'],M);
    out.(['massSweep_' sets{s,4}]) = M;
end
writeCSV(fullfile(folder,'largest_fully_melted_mass.csv'), ...
    ['Day_1summer_2winter,' hdr ',NoPCM_distillate_09_19_kg,NoPCM_distillate_24h_kg,' ...
     'NoPCM_distillate_after_sunset_kg,Change_24h_vs_noPCM_pct'],O);
[B,F,T] = sunsetOptimum(seasonQ{1},cs,p,out.massSweep_summer,folder);
out.optimum = B; out.gnpAtParaffinOptimum = F;
out.bestCombinations = bestCombinations(folder,[out.massSweep_summer(:,1:13); T],O);
out.depthSweep = A; out.largestFullyMelted = O;
figOptimisation(folder,A,out.massSweep_summer,T,B,cs,p);
figOptimumSteps(folder,B,F,cs,p);
end

function [B,F,T] = sunsetOptimum(q0,cs,p,M,folder)
% 5d: PCM mass with the most distillate after sunset at each water depth.
% The search starts from the best mass of the sweep (5b), covers the interval
% between its two neighbours in steps of 1 kg, then tests one p.optStep kg on
% either side of the best mass found.
% B: optimum of each material. F: every GNP content at the optimum mass of
% pure paraffin. T: all rows calculated here. In B and F the first row at each
% depth is the still without PCM.
B = []; F = []; T = zeros(0,13);
fprintf('Optimum PCM mass (most distillate after sunset), summer day:\n');
for d = p.optDepths
    ref = M(M(:,1)==100*d & M(:,3)==-1,1:13);
    B = [B; ref 0 0]; F = [F; ref 0 0]; %#ok<AGROW>
    for j = 2:cs.n
        X = M(M(:,1)==100*d & M(:,3)==100*cs.fractions(j),1:13);
        [~,k] = max(X(:,8));
        lo = X(max(k-1,1),4); hi = X(min(k+1,size(X,1)),4);
        [X,T] = addMasses(X,T,ceil(lo):floor(hi),q0,cs,p,j,d);
        [~,k] = max(X(:,8)); m = X(k,4);
        [X,T] = addMasses(X,T,[m-p.optStep m+p.optStep],q0,cs,p,j,d);
        [~,k] = max(X(:,8)); best = X(k,:);
        B = [B; best 100*(best(7:8)./ref(7:8)-1)]; %#ok<AGROW>
        if j == 2, mParaffin = best(4); end
        k = find(abs(X(:,4)-mParaffin)<1e-9,1);
        if isempty(k)
            [X,T] = addMasses(X,T,mParaffin,q0,cs,p,j,d); k = size(X,1);
        end
        F = [F; X(k,:) 100*(X(k,7:8)./ref(7:8)-1)]; %#ok<AGROW>
        fprintf('  water %g cm, %-22s %5.2f kg: after sunset %.3f kg, 24 h %.3f kg | at %5.2f kg: %.3f kg, %.3f kg\n', ...
            100*d,cs.names{j},best(4),best(8),best(7),mParaffin,X(k,8),X(k,7));
    end
end
hdr = ['Water_depth_cm,Water_mass_in_basin_kg,GNP_wt_pct,PCM_mass_kg,PCM_layer_thickness_mm,' ...
       'Distillate_09_19_kg,Distillate_24h_kg,Distillate_after_sunset_kg,' ...
       'Max_liquid_fraction,Full_melt_h,Refrozen_h,Peak_PCM_C,Peak_water_C,' ...
       'Change_24h_vs_noPCM_pct,Change_after_sunset_vs_noPCM_pct'];
writeCSV(fullfile(folder,'optimum_pcm_mass.csv'),hdr,B);
writeCSV(fullfile(folder,'gnp_at_paraffin_optimum_mass.csv'),hdr,F);
writeCSV(fullfile(folder,'optimum_search.csv'),strrep(hdr,',Change_24h_vs_noPCM_pct,Change_after_sunset_vs_noPCM_pct',''),T);
end

function [X,T] = addMasses(X,T,masses,q0,cs,p,j,d)
% Runs the masses that are not yet in X and appends them to X and T.
for m = masses
    if all(abs(X(:,4)-m) > 1e-9)
        r = optRow(q0,cs,p,j,d,m);
        X = [X; r]; T = [T; r]; %#ok<AGROW>
    end
end
end

function B = bestCombinations(folder,M,O)
% 5e: best combinations at each water depth on the summer day, taken from all
% masses calculated in 5b, 5c and 5d.
fid = fopen(fullfile(folder,'best_combinations_summer.csv'),'w');
fprintf(fid,['Water_depth_cm,Criterion,GNP_wt_pct,PCM_mass_kg,PCM_layer_thickness_mm,' ...
    'Distillate_24h_kg,Distillate_after_sunset_kg,Max_liquid_fraction\n']);
all_ = [M(:,1:13); O(O(:,1)==1,2:14)];
crit = {'Most distillate in 24 h (all cases)','Most distillate in 24 h (PCM stills)', ...
    'Most distillate after sunset','Largest PCM mass that melts completely'};
B = [];
fprintf('Best combinations, summer day (GNP -1 = no PCM):\n');
for d = unique(M(:,1))'
    X = all_(all_(:,1)==d,:); P = X(X(:,3)>=0,:); F = P(P(:,9)>0.999,:);
    [~,i1] = max(X(:,7)); [~,i2] = max(P(:,7)); [~,i3] = max(X(:,8)); [~,i4] = max(F(:,4));
    R = [X(i1,:); P(i2,:); X(i3,:); F(i4,:)];
    for c = 1:4
        fprintf(fid,'%g,"%s",%g,%g,%.6g,%.6f,%.6f,%.4f\n',d,crit{c},R(c,[3 4 5 7 8 9]));
        fprintf('  water %g cm, %-40s GNP %2g wt%%, PCM %6.3f kg: 24 h %.3f kg, after sunset %.3f kg\n', ...
            d,crit{c},R(c,[3 4 7 8]));
    end
    B = [B; (1:4)' R]; %#ok<AGROW>
end
fclose(fid);
end

function r = optRow(q0,cs,p,j,depth,mass)
% One 24 h run; returns the row written to the run set 5 tables.
q = q0; q.depth = depth;
if mass > 0, q.storageMass = mass; end
q = derived(q);
c = caseProperties(j,cs,q);
S = simulateCase(q,c);
hs = sunsetClock(p,q.dayNumber);
th = NaN; b = NaN(1,9); g = -1;
if c.useStorage, th = 1000*c.layerThickness; b = pcmBehaviour(S); g = 100*cs.fractions(j); end
if ~c.useStorage, mass = 0; end
r = [100*depth q.waterMass g mass th interp1(S.h,S.M,p.dayEndHour) S.M(end) ...
     S.M(end)-interp1(S.h,S.M,hs) b(9) b(2) b(3) b(5) max(S.Tw)];
end

function figOptimisation(folder,A,M,T,B,cs,p)
[col,sty] = caseStyle(); mk = {'o','s','d','^','v'};
% Distillate against water depth, all cases
f = figure('Color','w','Visible','off'); hold on;
for j = 1:cs.n
    k = (j-1) + (1:cs.n:size(A,1));
    plot(A(k,1),A(k,7),'Color',col(j,:),'LineStyle',sty{j},'Marker',mk{j},'LineWidth',1.6);
end
grid on; xlabel('Water depth (cm)'); ylabel('Distillate collected (24 h) (kg)');
title('Distillate vs water depth (summer day, 5.577 kg PCM)');
legend(cs.label,'Location','northeast');
savePNG(f,fullfile(folder,'fig1_yield_vs_water_depth.png'));
% 24 h and after-sunset distillate against PCM mass, one figure per depth
vars = [7 8];
yl = {'Distillate collected (24 h) (kg)','Distillate collected (after sunset) (kg)'};
for d = 100*p.optDepths
    f = figure('Color','w','Visible','off');
    ref = M(M(:,1)==d & M(:,3)==-1,:);
    for pnl = 1:2
        subplot(1,2,pnl); hold on; v = vars(pnl);
        plot([0 15.5],ref(v)*[1 1],'k:','LineWidth',1.4);
        for j = 2:cs.n
            k = M(:,1)==d & M(:,3)==100*cs.fractions(j);
            t = T(:,1)==d & T(:,3)==100*cs.fractions(j);
            L = sortrows([M(k,[4 v]); T(t,[4 v])]);    % sweep and optimum search
            plot(L(:,1),L(:,2),'Color',col(j,:),'LineStyle',sty{j},'Marker',mk{j},'LineWidth',1.6);
        end
        for j = 2:cs.n
            k = find(B(:,1)==d & B(:,3)==100*cs.fractions(j));
            plot(B(k,4),B(k,v),'p','MarkerSize',12,'MarkerFaceColor',col(j,:),'MarkerEdgeColor','k');
        end
        grid on; xlabel('PCM mass (kg)'); ylabel(yl{pnl}); xlim([0 15.5]);
        if pnl == 1
            title(sprintf('24 h, water depth %g cm',d));
            legend(['No PCM' cs.label(2:end)],'Location','southwest');
        else
            title(sprintf('After sunset, water depth %g cm',d));
        end
    end
    set(f,'Position',[50 50 1200 500]);
    savePNG(f,fullfile(folder,sprintf('fig2_yield_vs_pcm_mass_%gcm.png',d)));
end
end

function figOptimumSteps(folder,B,F,cs,p)
% Distillate after sunset: no PCM, pure paraffin at its optimum mass, GNP at
% that same mass, and GNP at its own optimum mass.
col = caseStyle(); d = 100*p.optDepths; n = numel(d);
f = figure('Color','w','Visible','off');
for i = 1:n
    subplot(n,1,i); hold on;
    X = F(F(:,1)==d(i),:); Y = B(B(:,1)==d(i),:); Y = Y(3:end,:);
    V = [X(:,8); Y(:,8)]; mass = [X(:,4); Y(:,4)];
    x = [1:cs.n cs.n+1.3+(0:cs.n-3)]; c = [1:cs.n 3:cs.n];
    for k = 1:numel(V)
        patch(x(k)+0.36*[-1 1 1 -1],V(k)*[0 0 1 1],0.45*col(c(k),:)+0.55,'EdgeColor','k');
        text(x(k),V(k)+0.02,sprintf('%.3f',V(k)),'HorizontalAlignment','center', ...
            'VerticalAlignment','bottom','FontSize',9);
        if mass(k) > 0
            text(x(k),0.12,sprintf('%g kg',mass(k)),'HorizontalAlignment','center','FontSize',9);
        end
    end
    tick = [cs.tick cs.tick(3:end)];
    set(gca,'XTick',x,'XTickLabel',tick,'YTick',0:0.5:1.5); xlim([0.4 x(end)+0.6]); ylim([0 1.7]);
    text(3.5,1.55,'PCM mass: optimum of pure paraffin','HorizontalAlignment','center','FontSize',9);
    text(mean(x(cs.n+1:end)),1.55,'PCM mass: own optimum','HorizontalAlignment','center','FontSize',9);
    plot((cs.n+0.65)*[1 1],[0 1.7],'k--');
    title(sprintf('Water depth %g cm',d(i))); box on;
    if i == 2, ylabel('Distillate collected (after sunset) (kg)'); end
    if i == n, xlabel('GNP content'); end
end
set(f,'Position',[50 50 640 780]);
savePNG(f,fullfile(folder,'fig3_optimum_steps.png'));
end

%% =====================================================================
%  FIGURES
%% =====================================================================
function [col,sty,lw] = caseStyle()
% Colour, line style and line width differ between cases, so the curves
% can still be told apart when printed in black and white.
col = [0 0 0; 0.10 0.25 0.60; 0.85 0.50 0.10; 0.20 0.60 0.30; 0.75 0.15 0.15];
sty = {'-','--','-.',':','-'};
lw  = [2.6 1.6 1.6 2.2 1.0];
end

function setTimeAxis(p,q)
xt = p.startHour:3:p.startHour+q.runHours;
if q.runHours>24, xt = p.startHour:6:p.startHour+q.runHours; end
xl = cell(size(xt));
for i = 1:numel(xt), xl{i} = sprintf('%02d',mod(xt(i),24)); end
xlim([p.startHour p.startHour+q.runHours]); set(gca,'XTick',xt,'XTickLabel',xl);
xlabel('Time (IST, h)'); grid on;
end

function savePNG(f,filename)
% Wide multi-panel figures get larger text so they stay readable when
% scaled to page width.
pos = get(f,'Position');
if pos(3) > 900
    set(findall(f,'-property','FontSize'),'FontSize',18);
    lg = [findall(f,'Type','legend'); findall(f,'Tag','legend')];
    if ~isempty(lg), set(lg,'FontSize',13); end
    print(f,filename,'-dpng','-r200');
else
    print(f,filename,'-dpng','-r300');
end
close(f);
end

function figRadiation(folder,tag,ttl,fineH,Gf,Gbf,Gdf,q)
f = figure('Color','w','Visible','off');
plot(fineH,Gf,'k-','LineWidth',2); hold on;
plot(fineH,Gbf,'r--','LineWidth',1.4); plot(fineH,Gdf,'b-.','LineWidth',1.4);
k = q.weather.h>0 & q.weather.h<=24;
plot(q.weather.h(k)-0.5,q.weather.ghi(k),'ko','MarkerSize',4);
grid on; xlim([0 24]); set(gca,'XTick',0:2:24);
xlabel('Time (IST, h)'); ylabel('Irradiance on horizontal surface (W/m^2)');
title(['Solar radiation - ' ttl]);
legend('Global (calculated)','Beam (calculated)','Diffuse (calculated)', ...
    'Global, ERA5 hourly mean (comparison)','Location','northwest');
savePNG(f,fullfile(folder,[tag '_fig1_radiation_I_vs_t.png']));
end

function figLines(folder,name,R,cs,p,q,field,idx,yl,ttl,showAmbient)
[col,sty,lw] = caseStyle();
f = figure('Color','w','Visible','off'); hold on;
for j = idx
    plot(R.h,R.S{j}.(field),'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j));
end
lg = cs.names(idx);
if showAmbient
    plot(R.h,R.S{1}.Q(:,12),'k:','LineWidth',1); lg = [lg {'Ambient'}];
end
setTimeAxis(p,q); ylabel(yl); title(ttl);
if strcmp(field,'Tw'), legend(lg,'Location','northeast'); else, legend(lg,'Location','northwest'); end
savePNG(f,fullfile(folder,[name '.png']));
end

function figPCM(folder,tag,ttl,R,cs,p,q)
[col,sty,lw] = caseStyle();
f = figure('Color','w','Visible','off');
subplot(2,1,1); hold on;
for j = 2:cs.n, plot(R.h,R.S{j}.Tp,'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
plot([R.h(1) R.h(end)],[p.solidusC p.solidusC],'k:',[R.h(1) R.h(end)],[p.liquidusC p.liquidusC],'k:');
setTimeAxis(p,q); xlabel(''); ylabel('PCM temperature (C)'); title(['PCM temperature - ' ttl]);
subplot(2,1,2); hold on;
for j = 2:cs.n, plot(R.h,R.S{j}.fl,'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
setTimeAxis(p,q); ylim([-0.02 1.05]); ylabel('Liquid fraction (-)');
legend(cs.names(2:cs.n),'Location','northeast');
savePNG(f,fullfile(folder,[tag '_fig3_PCM_temperature.png']));
end

function figHourly(folder,tag,ttl,hourEdges,hourly,cs,p,q)
[col] = caseStyle();
f = figure('Color','w','Visible','off');
hb = bar(hourEdges(1:end-1)+0.5,1000*hourly,1);
for j = 1:numel(hb), set(hb(j),'FaceColor',col(j,:)); end
setTimeAxis(p,q); ylabel('Hourly distillate (mL)');
title(['Hourly productivity - ' ttl]); legend(cs.names,'Location','northeast');
savePNG(f,fullfile(folder,[tag '_fig5_hourly_productivity.png']));
end

function figEnergy(folder,tag,ttl,e,cs)
% Share of absorbed solar energy over 24 h, by destination.
% Evaporation energy is released on the glass and leaves through it, so
% the glass losses already contain it; efficiency shows the useful part.
f = figure('Color','w','Visible','off');
subplot(1,2,1);
bar(e(:,12)); set(gca,'XTickLabel',cs.tick); grid on;
ylabel('Daily efficiency (%)'); title('Efficiency over 24 h'); xlabel('GNP content');
subplot(1,2,2);
bar([e(:,4) e(:,5) e(:,6)+e(:,7) -e(:,8)],'stacked');
set(gca,'XTickLabel',cs.tick); grid on; ylabel('Energy over 24 h (kWh per still)');
title('Where the absorbed energy leaves'); xlabel('GNP content');
yl = ylim; ylim([0 yl(2)*1.6]);
legend('Glass convection','Glass radiation','Side + bottom','Feed water', ...
    'Location','north','Orientation','horizontal');
set(f,'Position',[50 50 1200 520]);
savePNG(f,fullfile(folder,[tag '_fig6_energy_efficiency.png']));
end

function figGlassBasin(folder,tag,ttl,R,cs,p,q)
[col,sty,lw] = caseStyle();
f = figure('Color','w','Visible','off');
subplot(2,1,1); hold on;
for j = 1:cs.n, plot(R.h,R.S{j}.Tb,'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
setTimeAxis(p,q); xlabel(''); ylabel('Basin plate (C)'); title(['Basin and glass temperature - ' ttl]);
legend(cs.names,'Location','northeast');
subplot(2,1,2); hold on;
for j = 1:cs.n, plot(R.h,R.S{j}.Tw-R.S{j}.Tg,'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
setTimeAxis(p,q); ylabel('Water - glass (K)');
savePNG(f,fullfile(folder,[tag '_fig7_basin_glass_temperature.png']));
end

function figPCMEnergy(folder,tag,ttl,R,cs,p,q)
[col,sty,lw] = caseStyle();
f = figure('Color','w','Visible','off');
subplot(2,1,1); hold on;
for j = 2:cs.n, plot(R.h,R.S{j}.Epcm/3.6e6,'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
setTimeAxis(p,q); xlabel(''); ylabel('Energy stored in PCM (kWh)');
title(['PCM charging and discharging - ' ttl]); legend(cs.names(2:cs.n),'Location','northeast');
subplot(2,1,2); hold on;
for j = 2:cs.n, plot(R.h,R.S{j}.Q(:,11),'Color',col(j,:),'LineStyle',sty{j},'LineWidth',lw(j)); end
plot([R.h(1) R.h(end)],[0 0],'k:');
setTimeAxis(p,q); ylabel('Basin to PCM heat flow (W)');
savePNG(f,fullfile(folder,[tag '_fig8_PCM_energy_power.png']));
end

function figSplit(folder,tag,ttl,split,cs,sunset)
f = figure('Color','w','Visible','off');
bar(split(:,1:2),'stacked'); set(gca,'XTickLabel',cs.label); grid on;
ylabel('Distillate over 24 h (kg per still)');
title(sprintf('Sunshine vs after-sunset production (sunset %s IST) - %s',clockText(sunset),ttl));
legend('09:00 to sunset','Sunset to 09:00','Location','southoutside','Orientation','horizontal');
savePNG(f,fullfile(folder,[tag '_fig9_sunshine_vs_night.png']));
end

function figDepth(folder,DS)
d = DS(:,1); D = DS(:,2:end);
f = figure('Color','w','Visible','off');
subplot(1,2,1);
plot(d,D(:,2),'k-o',d,D(:,4),'b-s',d,D(:,6),'r-^','LineWidth',1.6);
grid on; xlabel('Water depth (cm)'); ylabel('24 h distillate (kg per still)');
title('Yield vs water depth'); legend('No PCM','Paraffin','5 wt% GNP','Location','southwest');
subplot(1,2,2);
plot(d,100*(D(:,4)./D(:,2)-1),'b-s',d,100*(D(:,6)./D(:,2)-1),'r-^','LineWidth',1.6);
hold on; plot([0 5.5],[0 0],'k:'); grid on; xlim([0 5.5]); ylim([-8 1]);
xlabel('Water depth (cm)'); ylabel('24 h yield change vs no PCM (%)');
title('PCM effect vs water depth'); legend('Paraffin','5 wt% GNP','Location','northwest');
set(f,'Position',[50 50 1100 450]);
savePNG(f,fullfile(folder,'fig1_depth_sweep.png'));
end

function figTornado(folder,names,lo,hi)
nP = numel(names);
[~,o] = sort(max(abs([lo hi]),[],2),'ascend');
f = figure('Color','w','Visible','off'); hold on;
for i = 1:nP
    k = o(i);
    barh(i,lo(k),0.6,'FaceColor',[0.25 0.45 0.75]);
    barh(i,hi(k),0.6,'FaceColor',[0.85 0.45 0.15]);
end
set(gca,'YTick',1:nP,'YTickLabel',names(o)); grid on; ylim([0.4 nP+0.6]);
xlabel('Change in 24 h yield of the 5 wt% GNP still (%)');
title('One-at-a-time sensitivity (summer day)');
legend('Low value','High value','Location','southwest');
set(f,'Position',[50 50 1200 520]);
savePNG(f,fullfile(folder,'fig2_tornado.png'));
end

function figLowMelt(folder,tab,cs,p)
f = figure('Color','w','Visible','off');
for d = 1:2
    rows = (d-1)*cs.n + (1:cs.n);
    subplot(1,2,d); bar([tab(rows,4) tab(rows,6)]);
    set(gca,'XTickLabel',cs.tick); grid on; ylabel('24 h distillate (kg per still)');
    xlabel('GNP content'); title(sprintf('%s day',p.seasonNames{d}));
    yl = ylim; ylim([0 yl(2)*1.25]);
    legend(sprintf('%g-%g C',p.solidusC,p.liquidusC), ...
        sprintf('%g-%g C',p.lowSolidusC,p.lowLiquidusC),'Location','north','Orientation','horizontal');
end
set(f,'Position',[50 50 1200 500]);
savePNG(f,fullfile(folder,'fig_low_melt_yield_comparison.png'));
end

function summaryFigure(results,p,cs,folder)
f = figure('Color','w','Visible','off');
for d = 1:2
    R = results.(lower(p.seasonNames{d}));
    subplot(1,2,d); bar([R.yieldDay R.yieldRun]);
    set(gca,'XTickLabel',cs.tick); grid on; ylabel('Distillate (kg per still)'); xlabel('GNP content');
    title(sprintf('%s, %04d-%02d-%02d',p.seasonNames{d},R.date));
    yl = ylim; ylim([0 yl(2)*1.2]);
    legend('09:00-19:00','24 h','Location','north','Orientation','horizontal');
end
set(f,'Position',[50 50 1200 500]);
savePNG(f,fullfile(folder,'fig0_yield_summary_both_days.png'));
end

%% =====================================================================
%  UTILITIES
%% =====================================================================
function s = clockText(h)
if isnan(h), s = '-'; return; end
m = round(mod(h,24)*60);
s = sprintf('%02d:%02d',floor(m/60),mod(m,60));
end

function writeCSV(filename,header,data)
fid = fopen(filename,'w');
if fid<0, error('Cannot write output file: %s',filename); end
fprintf(fid,'%s\n',header);
fmt = [repmat('%.10g,',1,size(data,2)-1) '%.10g\n'];
fprintf(fid,fmt,data');
fclose(fid);
end
