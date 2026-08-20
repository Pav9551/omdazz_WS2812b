
module top(
    input  wire CLOCK_50,
	 input  wire INP, 
    output wire WS2812_OUT,
	 
	 output wire [7:0] SEG1,
    output wire [3:0] SEL1,
	 
	 input  wire key1,
	 input  wire key2,
	 input  wire key3,
	 input  wire key4
);

    localparam integer LED_NUM       = 16;
    localparam integer TICK_1SEC     = 50_000_000;
    localparam integer COUNTER_WIDTH = 26;

    reg [COUNTER_WIDTH-1:0] sec_count;
    reg [LED_NUM-1:0]       led_mask;
	 wire [32-1:0]       rx_data;
	 wire rx_ready;
	 reg [LED_NUM:0]       rx_data_value;
	 
	 reg [7:0] addr = 0;
	 reg [7:0] len = 0;
	 reg [31:0] btn_counter;
	 reg [31:0] display_counter;
	 
    initial begin
        sec_count = 0;
        led_mask  = 10'b0000000001;
    end
	 
	 reg [3:0] dots;
	 wire [13:0] binary_value;
    wire [15:0] hex_num;
	 reg  [15:0] bcd_value;
	 reg out_num = 1;
	 wire [15:0] BCD_VALUE;
	 assign BCD_VALUE = out_num ? hex_num : bcd_value;
	 
	 
	
    // Например, отображаем десятичное число 2026.
    // В реальном проекте binary_value может быть счётчиком,
    // результатом измерения, значением регистра и т. п.
    assign binary_value = 14'd2026;
	 
	 bin14_to_bcd4 u_bin_to_bcd (
        .bin (rx_data_value),
        .bcd (hex_num)
    );
	 
	 seg7_4digit u_seg7 (
        .clk_50m   (CLOCK_50),
        .value     (BCD_VALUE),//.value     (16'h2026),
        .dp_enable (dots),
        .seg       (SEG1),
        .sel       (SEL1)
    );

    /*always @(posedge CLOCK_50) begin
        if (sec_count == TICK_1SEC - 1) begin
            sec_count <= 0;

            // LED0 -> LED1 -> ... -> LED9 -> LED0
            led_mask <= {led_mask[LED_NUM-2:0], led_mask[LED_NUM-1]};
        end
        else begin
            sec_count <= sec_count + 1'b1;
        end
    end*/
	 FO_RECEIVER_TEST u_receiver (
		.CLOCK (CLOCK_50), 
		.FO_INP (INP), 
		.DATA (rx_data),  // Полученные данные
		.DATA_READY(rx_ready)             // Сигнал, что данные получены, сигнал "1" 20 нс
		//.ERR_CONNECT_FAIL,       // Потеря сигнала 
		//.ERR_INVALID_DATA 
	 );
    omdazz_WS2812b #(
        .WS2812_NUM(LED_NUM),
        .CLK_FRE     (50_000_000)
    ) u_ws2812 (
        .CLOCK_50(CLOCK_50),
        .LED_MASK(rx_data_value),
        .WS2812  (WS2812_OUT)
    );
	 
	 
			 // Стабильные уровни кнопок
		wire [3:0] keys_filtered;
		// Импульсы на один такт при нажатии
		wire [3:0] keys_pulse;

		// 50 МГц × 10 мс = 500_000 тактов
	 btn_debounce #(
			 .DEBOUNCE_TICKS(500_000)
		) u_button1 (
			 .clk        (CLOCK_50),
			 .btn_in     (~key1),  // если кнопка активна нулём
			 .btn_stable (keys_filtered[0]),
			 .btn_pressed(keys_pulse[0])
		);

	 btn_debounce #(
			 .DEBOUNCE_TICKS(500_000)
		) u_button2 (
			 .clk        (CLOCK_50),
			 .btn_in     (~key2),   // если кнопка активна нулём
			 .btn_stable (keys_filtered[1]),
			 .btn_pressed(keys_pulse[1])
		);

	 btn_debounce #(
			 .DEBOUNCE_TICKS(500_000)
		) u_button3 (
			 .clk        (CLOCK_50),
			 .btn_in     (~key3),   // если кнопка активна нулём
			 .btn_stable (keys_filtered[2]),
			 .btn_pressed(keys_pulse[2])
		);

	 btn_debounce #(
			 .DEBOUNCE_TICKS(500_000)
		) u_button4 (
			 .clk        (CLOCK_50),
			 .btn_in     (~key4),  // если кнопка активна нулём
			 .btn_stable (keys_filtered[3]),
			 .btn_pressed(keys_pulse[3])
		);
	 
	 localparam ST_SWITCH_ADDR = 1'd0;
	 localparam ST_SWITCH_LEN  = 1'd1;
	 reg state = ST_SWITCH_ADDR;
	 
	 reg btn_pushed;
	 reg [3:0] keys_latch;
	 
	 always @(posedge CLOCK_50) begin
		if (keys_filtered > 0) begin
			keys_latch <= keys_filtered | keys_latch;
			if (btn_counter < 100_000_000) begin
				btn_counter <= btn_counter + 1;
			end else begin
				btn_pushed <= 1;
			end
		end else begin
			btn_counter <= 0;
			btn_pushed <= 1;
		end
		
		if (btn_pushed && display_counter == 0) begin
			keys_latch <= 0;
			btn_pushed <= 0;
			case (keys_latch) 
				4'b1000: begin
					display_counter <= 100_000_000;
					if (state == ST_SWITCH_ADDR) begin
						addr <= addr + 1;
					end else begin
						len  <= len + 1;
					end
				end
				4'b0001: begin
					display_counter <= 100_000_000;
					if (state == ST_SWITCH_ADDR) begin
						addr <= addr - 1;
					end else begin
						len  <= len - 1;
					end
				end
				4'b1001: begin
					display_counter <= 100_000_000;
					state <= state + 1;
				end
				default: begin end
			endcase
		end	
			
		if (display_counter > 50_000_000) begin
			display_counter <= display_counter - 1;
			out_num <= 0;
			if (state == ST_SWITCH_ADDR) begin
				bcd_value <= 16'hADDF;
			end else begin
				bcd_value <= 16'hCEBF;
			end
		end else if (display_counter > 0) begin
			display_counter <= display_counter - 1;
			out_num <= 1;
			dots = 4'b1111;
			if (state == ST_SWITCH_ADDR) begin
				rx_data_value <= addr;
			end else begin
				rx_data_value <= len;
			end
		end else if (rx_ready) begin
			case (len)
				9:  rx_data_value <= rx_data[addr +: 9];
				10: rx_data_value <= rx_data[addr +: 10];
				11: rx_data_value <= rx_data[addr +: 11];
				12: rx_data_value <= rx_data[addr +: 12];
				13: rx_data_value <= rx_data[addr +: 13];
				14: rx_data_value <= rx_data[addr +: 14];
				15: rx_data_value <= rx_data[addr +: 15];
				16: rx_data_value <= rx_data[addr +: 16];
				default: rx_data_value <= rx_data[addr +: 8];
			endcase
			dots = 4'b0000;
		end
	 end
endmodule