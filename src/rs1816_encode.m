function codedBits = rs1816_encode(messageBits)
%RS1816_ENCODE Encode binary data with shortened RS(18,16) over GF(2^8).

messageBits = logical(messageBits(:));
bitsPerBlock = 16 * 8;
if mod(numel(messageBits), bitsPerBlock) ~= 0
    error("RS(18,16) input length must be a multiple of 128 bits.");
end

messageBytes = bi2de(reshape(messageBits, 8, []).', "left-msb");
messageBlocks = reshape(messageBytes, 16, []).';
codewordBlocks = rsenc(gf(messageBlocks, 8), 18, 16);
codewordBytes = reshape(codewordBlocks.x.', [], 1);
codewordBitRows = de2bi(codewordBytes, 8, "left-msb");
codedBits = logical(reshape(codewordBitRows.', [], 1));
end
