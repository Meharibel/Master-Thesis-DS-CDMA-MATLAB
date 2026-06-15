function messageBits = rs1816_decode(codedBits)
%RS1816_DECODE Decode shortened RS(18,16) binary codewords over GF(2^8).

codedBits = logical(codedBits(:));
bitsPerCodeword = 18 * 8;
if mod(numel(codedBits), bitsPerCodeword) ~= 0
    error("RS(18,16) codeword length must be a multiple of 144 bits.");
end

codewordBytes = bi2de(reshape(codedBits, 8, []).', "left-msb");
codewordBlocks = reshape(codewordBytes, 18, []).';
messageBlocks = rsdec(gf(codewordBlocks, 8), 18, 16);
messageBytes = reshape(messageBlocks.x.', [], 1);
messageBitRows = de2bi(messageBytes, 8, "left-msb");
messageBits = logical(reshape(messageBitRows.', [], 1));
end
