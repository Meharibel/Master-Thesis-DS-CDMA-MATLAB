function output = simulate_thesis_link( ...
    informationBits, transmitCode, receiveCode, snrDb, ...
    jammerToSignalDb, cfg, randomSeedOffset)
%SIMULATE_THESIS_LINK Simulate one complete Figure 4.1 link configuration.

informationBits = logical(informationBits(:));
transmitBits = apply_periodic_code(informationBits, transmitCode);
encodedBits = rs1816_encode(transmitBits);

transmittedSymbols = qammod( ...
    double(encodedBits), cfg.modulationOrder, "gray", ...
    InputType="bit", UnitAveragePower=false);
signalPower = mean(abs(transmittedSymbols).^2);

output.ber = zeros(size(snrDb));
output.constellation = [];

for snrIndex = 1:numel(snrDb)
    receivedSymbols = apply_channel( ...
        transmittedSymbols, signalPower, snrDb(snrIndex), ...
        jammerToSignalDb, ...
        cfg.randomSeed + 1000*randomSeedOffset + snrIndex);

    if snrDb(snrIndex) == cfg.constellationSnrDb
        numberToKeep = min( ...
            cfg.maximumConstellationPoints, numel(receivedSymbols));
        output.constellation = receivedSymbols(1:numberToKeep);
    end

    demodulatedBits = qamdemod( ...
        receivedSymbols, cfg.modulationOrder, "gray", ...
        OutputType="bit", UnitAveragePower=false);
    decodedBits = rs1816_decode(demodulatedBits);
    recoveredBits = apply_periodic_code(decodedBits, receiveCode);
    output.ber(snrIndex) = mean(recoveredBits ~= informationBits);
end

if isempty(output.constellation)
    constellationSymbols = apply_channel( ...
        transmittedSymbols, signalPower, cfg.constellationSnrDb, ...
        jammerToSignalDb, ...
        cfg.randomSeed + 1000*randomSeedOffset + 99);
    numberToKeep = min( ...
        cfg.maximumConstellationPoints, numel(constellationSymbols));
    output.constellation = constellationSymbols(1:numberToKeep);
end
end

function outputBits = apply_periodic_code(inputBits, code)
inputBits = logical(inputBits(:));
if isempty(code)
    outputBits = inputBits;
    return;
end

code = logical(code(:));
repetitions = ceil(numel(inputBits) / numel(code));
codeStream = repmat(code, repetitions, 1);
outputBits = xor(inputBits, codeStream(1:numel(inputBits)));
end

function receivedSymbols = apply_channel( ...
    transmittedSymbols, signalPower, snrDb, jammerToSignalDb, seed)
rng(seed, "twister");
receivedSymbols = awgn(transmittedSymbols, snrDb, "measured");

if isfinite(jammerToSignalDb)
    jammerPower = signalPower * 10^(jammerToSignalDb/10);
    jammer = sqrt(jammerPower/2) .* ( ...
        randn(size(receivedSymbols)) + ...
        1i*randn(size(receivedSymbols)));
    receivedSymbols = receivedSymbols + jammer;
end
end
