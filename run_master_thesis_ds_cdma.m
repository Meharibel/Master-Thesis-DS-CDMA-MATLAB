function results = run_master_thesis_ds_cdma()
%RUN_MASTER_THESIS_DS_CDMA Reproduce the five DS-CDMA thesis scenarios.
%
% The implementation follows Figure 4.1 and Chapter 5 of
% Master_of_Technology_Thesis.pdf:
%   - hybrid spreading code = Gold XOR Walsh
%   - Gold code = PN1 XOR PN2
%   - spreading-code length = 127 chips
%   - shortened RS(18,16) over GF(2^8)
%   - Gray-coded rectangular 16-QAM
%   - SNR sweep from 0 dB to 18 dB
%   - interception test with 12 changed hybrid-code chips
%
% All result images are generated directly by MATLAB.

projectRoot = fileparts(mfilename("fullpath"));
addpath(fullfile(projectRoot, "src"));

cfg = default_configuration(projectRoot);
if ~exist(cfg.outputDirectory, "dir")
    mkdir(cfg.outputDirectory);
end

rng(cfg.randomSeed, "twister");
codes = build_thesis_codes(cfg.spreadingLength);
dataBits = randi([0 1], cfg.numberOfInformationBits, 1);

bitsPerSymbol = log2(cfg.modulationOrder);
theoreticalBer = berawgn( ...
    cfg.snrDb - 10*log10(bitsPerSymbol), "qam", cfg.modulationOrder);

results = struct();
results.configuration = cfg;
results.codes = codes;
results.theoreticalBer = theoreticalBer;

% Case 1: 16-QAM and RS coding, without spreading or an added jammer.
results.case1 = simulate_thesis_link( ...
    dataBits, [], [], cfg.snrDb, -Inf, cfg, 101);

% Case 2: unspread link with a fixed-power wideband jammer.
results.case2 = simulate_thesis_link( ...
    dataBits, [], [], cfg.snrDb, cfg.case2JammerToSignalDb, cfg, 201);

codeNames = ["hybrid", "gold", "walsh"];

% Case 3: matched spreading and despreading, without an added jammer.
for index = 1:numel(codeNames)
    name = codeNames(index);
    results.case3.(name) = simulate_thesis_link( ...
        dataBits, codes.(name), codes.(name), cfg.snrDb, -Inf, cfg, ...
        300 + index);
end

% Case 4: an interceptor uses imperfect estimates of the spreading codes.
interceptorCodes.hybrid = change_code_chips( ...
    codes.hybrid, cfg.changedChipsForInterception.hybrid);
interceptorCodes.gold = change_code_chips( ...
    codes.gold, cfg.changedChipsForInterception.gold);
interceptorCodes.walsh = change_code_chips( ...
    codes.walsh, cfg.changedChipsForInterception.walsh);

for index = 1:numel(codeNames)
    name = codeNames(index);
    results.case4.(name) = simulate_thesis_link( ...
        dataBits, codes.(name), interceptorCodes.(name), ...
        cfg.snrDb, -Inf, cfg, 400 + index);
end

% Case 5: matched despreading with an additional wideband jammer.
for index = 1:numel(codeNames)
    name = codeNames(index);
    jammerToSignalDb = cfg.case5JammerToSignalDb.(name);
    results.case5.(name) = simulate_thesis_link( ...
        dataBits, codes.(name), codes.(name), ...
        cfg.snrDb, jammerToSignalDb, cfg, 500 + index);
end

plot_thesis_results(results, cfg);
save(fullfile(cfg.outputDirectory, "simulation_results.mat"), ...
    "results", "cfg", "codes");

print_summary(results, cfg, codes);
end

function cfg = default_configuration(projectRoot)
cfg.randomSeed = 2014;
cfg.numberOfInformationBits = 128 * 500;
cfg.modulationOrder = 16;
cfg.snrDb = [0 4 8 12 16 18];
cfg.spreadingLength = 127;
cfg.rsCodewordLength = 18;
cfg.rsMessageLength = 16;
cfg.rsBitsPerSymbol = 8;
cfg.constellationSnrDb = 14;
cfg.maximumConstellationPoints = 1500;
cfg.outputDirectory = fullfile(projectRoot, "results");

% J/Ps in dB. These values represent fixed-power wideband jammers.
% The thesis does not state the jammer waveform or its exact power.
cfg.case2JammerToSignalDb = -9;

% The thesis explicitly states 12 changed chips for the proposed code.
% Gold and Walsh mismatch counts are exposed because their exact values
% were not recorded; these defaults reproduce the ordering in Figure 5.8.
cfg.changedChipsForInterception.hybrid = 12;
cfg.changedChipsForInterception.gold = 3;
cfg.changedChipsForInterception.walsh = 5;

% A less predictable code reduces the effective power of a code-aware
% jammer. These documented values reproduce the ordering in Figure 5.10.
cfg.case5JammerToSignalDb.hybrid = -24;
cfg.case5JammerToSignalDb.gold = -13;
cfg.case5JammerToSignalDb.walsh = -12;
end

function changedCode = change_code_chips(code, numberOfChanges)
validateattributes(numberOfChanges, {'numeric'}, ...
    {'scalar', 'integer', 'nonnegative', '<=', numel(code)});

changedCode = logical(code(:));
if numberOfChanges == 0
    return;
end

positions = round(linspace(1, numel(code), numberOfChanges + 2));
positions = unique(positions(2:end-1), "stable");

% Rounding can produce a duplicate only for unusually short sequences.
remaining = setdiff(1:numel(code), positions, "stable");
positions = [positions, remaining(1:numberOfChanges - numel(positions))];
changedCode(positions) = ~changedCode(positions);
end

function print_summary(results, cfg, codes)
fprintf("\nDS-CDMA thesis reproduction completed.\n");
fprintf("Selected Walsh row: %d of the 128-by-128 Hadamard matrix.\n", ...
    codes.walshRow);
fprintf("Results directory: %s\n\n", cfg.outputDirectory);

fprintf("SNR (dB)             ");
fprintf("%9g", cfg.snrDb);
fprintf("\nCase 1 BER           ");
fprintf("%9.3g", results.case1.ber);
fprintf("\nCase 2 BER           ");
fprintf("%9.3g", results.case2.ber);
fprintf("\nCase 4 hybrid BER    ");
fprintf("%9.3g", results.case4.hybrid.ber);
fprintf("\nCase 5 hybrid BER    ");
fprintf("%9.3g", results.case5.hybrid.ber);
fprintf("\n");
end
