function verify_master_thesis_ds_cdma()
%VERIFY_MASTER_THESIS_DS_CDMA Check code construction and saved outputs.

projectRoot = fileparts(mfilename("fullpath"));
addpath(fullfile(projectRoot, "src"));

codes = build_thesis_codes(127);
assert(numel(codes.hybrid) == 127, ...
    "The proposed spreading code must contain 127 chips.");
assert(isequal(codes.gold, xor(codes.pn1, codes.pn2)), ...
    "Gold must equal PN1 XOR PN2.");
assert(isequal(codes.hybrid, xor(codes.gold, codes.walsh)), ...
    "The proposed code must equal Gold XOR Walsh.");

rng(99, "twister");
messageBits = logical(randi([0 1], 128 * 8, 1));
decodedBits = rs1816_decode(rs1816_encode(messageBits));
assert(isequal(messageBits, decodedBits), ...
    "The shortened RS(18,16) encoder/decoder round trip failed.");

resultFile = fullfile(projectRoot, "results", "simulation_results.mat");
assert(isfile(resultFile), "Run run_master_thesis_ds_cdma first.");
saved = load(resultFile, "results", "cfg");
assert(isequal(saved.cfg.snrDb, [0 4 8 12 16 18]), ...
    "The saved SNR grid does not match Chapter 5.");
assert(isfield(saved.results, "case1") && ...
       isfield(saved.results, "case2") && ...
       isfield(saved.results, "case3") && ...
       isfield(saved.results, "case4") && ...
       isfield(saved.results, "case5"), ...
    "One or more thesis cases are missing.");

pngFiles = dir(fullfile(projectRoot, "results", "figure_5_*.png"));
figFiles = dir(fullfile(projectRoot, "results", "figure_5_*.fig"));
assert(numel(pngFiles) == 10, "Expected ten MATLAB PNG figures.");
assert(numel(figFiles) == 10, "Expected ten editable MATLAB FIG files.");

fprintf("Verification passed: codes, RS codec, five cases, and ten figures.\n");
end
