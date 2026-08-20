module seg7_4digit (
    input  wire        clk_50m,
    input  wire [15:0] value,       // четыре HEX-цифры
    input  wire [3:0]  dp_enable,   // точки для разрядов, 1 = включить
    output reg  [7:0]  seg,         // {dp,g,f,e,d,c,b,a}, active-low
    output reg  [3:0]  sel          // active-low
);

    reg [15:0] refresh_cnt = 0;
    reg [1:0]  scan = 0;
    reg [3:0]  hex_digit;
    reg        dp;

    always @(posedge clk_50m) begin
        refresh_cnt <= refresh_cnt + 1'b1;

        if (&refresh_cnt)
            scan <= scan + 1'b1;
    end

    always @(*) begin
        sel       = 4'b1111;
        hex_digit = 4'h0;
        dp        = 1'b0;

        case (scan)
            2'd0: begin
                sel       = 4'b1110;
                hex_digit = value[3:0];
                dp        = dp_enable[0];
            end

            2'd1: begin
                sel       = 4'b1101;
                hex_digit = value[7:4];
                dp        = dp_enable[1];
            end

            2'd2: begin
                sel       = 4'b1011;
                hex_digit = value[11:8];
                dp        = dp_enable[2];
            end

            2'd3: begin
                sel       = 4'b0111;
                hex_digit = value[15:12];
                dp        = dp_enable[3];
            end
        endcase
    end

    always @(*) begin
        // {g,f,e,d,c,b,a}; 0 = сегмент включён
        case (hex_digit)
            4'h0: seg[6:0] = 7'b1000000;
            4'h1: seg[6:0] = 7'b1111001;
            4'h2: seg[6:0] = 7'b0100100;
            4'h3: seg[6:0] = 7'b0110000;
            4'h4: seg[6:0] = 7'b0011001;
            4'h5: seg[6:0] = 7'b0010010;
            4'h6: seg[6:0] = 7'b0000010;
            4'h7: seg[6:0] = 7'b1111000;
            4'h8: seg[6:0] = 7'b0000000;
            4'h9: seg[6:0] = 7'b0010000;
            4'hA: seg[6:0] = 7'b0001000;
            4'hB: seg[6:0] = 7'b0000011;  // H
            4'hC: seg[6:0] = 7'b0000110;  // L
            4'hD: seg[6:0] = 7'b0100001;
            4'hE: seg[6:0] = 7'b0000110;
            4'hF: seg[6:0] = 7'b1111111;
            default: seg[6:0] = 7'b1111111;
        endcase

        seg[7] = ~dp;
    end

endmodule