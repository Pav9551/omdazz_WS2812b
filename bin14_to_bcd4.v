//https://github.com/HKpro2090/Basic-Calculator-implementation-using-Verilog/blob/main/README.md
module bin14_to_bcd4 (
    input  wire [15:0] bin,   // 0...9999
    output reg  [15:0] bcd    // {thousands, hundreds, tens, ones}
);

    integer i;
    reg [29:0] shift;

    always @(*) begin
        shift = 30'd0;
        shift[13:0] = bin > 9999 ? 9999 : bin;

        for (i = 0; i < 14; i = i + 1) begin
            // Перед очередным сдвигом корректируем BCD-тетрады.
            if (shift[17:14] >= 5)
                shift[17:14] = shift[17:14] + 3;

            if (shift[21:18] >= 5)
                shift[21:18] = shift[21:18] + 3;

            if (shift[25:22] >= 5)
                shift[25:22] = shift[25:22] + 3;

            if (shift[29:26] >= 5)
                shift[29:26] = shift[29:26] + 3;

            shift = shift << 1;
        end

        bcd = shift[29:14];
    end

endmodule