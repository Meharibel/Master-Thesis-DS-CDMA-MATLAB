function codes = build_thesis_codes(sequenceLength)
%BUILD_THESIS_CODES Generate PN, Gold, Walsh, and Gold-XOR-Walsh codes.

if sequenceLength ~= 127
    error("The thesis model requires a spreading length of 127 chips.");
end

% Degree-seven primitive polynomials produce maximum-length sequences.
% The thesis did not record its taps or seeds, so these reproducible
% choices are kept here in one place.
pn1Generator = comm.PNSequence( ...
    Polynomial=[7 3 0], ...
    InitialConditions=[1 0 0 0 0 0 1], ...
    SamplesPerFrame=sequenceLength, ...
    OutputDataType="logical");
pn2Generator = comm.PNSequence( ...
    Polynomial=[7 3 2 1 0], ...
    InitialConditions=[1 1 0 1 0 0 1], ...
    SamplesPerFrame=sequenceLength, ...
    OutputDataType="logical");

pn1 = pn1Generator();
pn2 = pn2Generator();
gold = xor(pn1, pn2);

% The thesis says the Walsh row was selected for maximum randomness but
% does not identify it. Search all nonconstant rows and select the hybrid
% with the smallest balance and periodic-autocorrelation penalty.
hadamardMatrix = hadamard(sequenceLength + 1);
bestScore = Inf;
bestRow = 2;
bestWalsh = false(sequenceLength, 1);

for row = 2:size(hadamardMatrix, 1)
    walshCandidate = hadamardMatrix(row, 2:end).' < 0;
    hybridCandidate = xor(gold, walshCandidate);
    bipolar = 1 - 2*double(hybridCandidate);

    spectrum = fft(bipolar);
    periodicAutocorrelation = real(ifft(abs(spectrum).^2));
    sidelobePenalty = max(abs(periodicAutocorrelation(2:end))) ...
        / sequenceLength;
    balancePenalty = abs(mean(bipolar));
    score = sidelobePenalty + balancePenalty;

    if score < bestScore
        bestScore = score;
        bestRow = row;
        bestWalsh = walshCandidate;
    end
end

codes.pn1 = pn1;
codes.pn2 = pn2;
codes.pn = pn1;
codes.gold = gold;
codes.walsh = bestWalsh;
codes.hybrid = xor(gold, bestWalsh);
codes.walshRow = bestRow;
codes.randomnessScore = bestScore;
end
