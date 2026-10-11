module top(
   input  CLOCK_50,
   // Прием с оптоволокна:
   input  INP, 
   // Кнопки:
   input  key1,
   input  key2,
   input  key3,
   input  key4,

   // Светодиодная лента:
   output WS2812_OUT,  
   // Дисплей:
   output [7:0] SEG1, 
   output [3:0] SEL1
);

localparam TICKS_PER_SEC = 50_000_000;


// Получение данных с оптоволокна
localparam RX_DATA_WIDTH = 256;
wire rx_ready;
wire [RX_DATA_WIDTH-1:0] rx_data_wire;
wire [$clog2(RX_DATA_WIDTH + 1):0] rx_width_wire;
wire rx_con_fail_wire;
wire rx_inv_data_wire;

FO_RECEIVER_TEST #(
   .DATA_WIDTH(RX_DATA_WIDTH)
) u_receiver (
   .CLOCK       (CLOCK_50),
   .FO_INP      (INP),
   .DATA        (rx_data_wire),
   .RECEIV_WIDTH(rx_width_wire),
   .DATA_READY  (rx_ready),
   .ERR_CONNECT_FAIL(rx_con_fail_wire), 
   .ERR_INVALID_DATA(rx_inv_data_wire)
);

reg [RX_DATA_WIDTH-1:0] rx_data;
reg [$clog2(RX_DATA_WIDTH + 1):0] rx_width;
reg rx_con_fail;
reg rx_inv_data;


// Кнопки
reg  [3:0] keys_latch;     // Запоминаем все нажатия за малый период времени
wire [3:0] keys_filtered;  // Стабильные уровни кнопок
wire [3:0] keys_pulse;     // Импульсы на один такт при нажатии

btn_debounce #(
   .DEBOUNCE_TICKS(TICKS_PER_SEC / 100)
) u_button1 (
   .clk        (CLOCK_50),
   .btn_in     (~key1),
   .btn_stable (keys_filtered[0]),
   .btn_pressed(keys_pulse[0])
);

btn_debounce #(
   .DEBOUNCE_TICKS(TICKS_PER_SEC / 100)
) u_button2 (
   .clk        (CLOCK_50),
   .btn_in     (~key2), 
   .btn_stable (keys_filtered[1]),
   .btn_pressed(keys_pulse[1])
);

btn_debounce #(
   .DEBOUNCE_TICKS(TICKS_PER_SEC / 100)
) u_button3 (
   .clk        (CLOCK_50),
   .btn_in     (~key3), 
   .btn_stable (keys_filtered[2]),
   .btn_pressed(keys_pulse[2])
);

btn_debounce #(
   .DEBOUNCE_TICKS(TICKS_PER_SEC / 100)
) u_button4 (
   .clk        (CLOCK_50),
   .btn_in     (~key4),
   .btn_stable (keys_filtered[3]),
   .btn_pressed(keys_pulse[3])
);


// Управление светодиодной лентой
localparam LED_NUM = 16;
reg [15:0] data_to_led;

omdazz_WS2812b #(
   .WS2812_LED_NUM(LED_NUM),
   .CLK_FRE       (TICKS_PER_SEC)
) u_ws2812 (
   .CLOCK_50(CLOCK_50),
   .LED_MASK(data_to_led),
   .WS2812  (WS2812_OUT)
);


// Управление дисплеем
reg  [3:0] dots;

reg manual_data_out;
reg  [15:0] data_to_display;
reg  [15:0] num_to_display;
wire [15:0] hex_num;

wire [15:0] sys_data_to_display;
assign sys_data_to_display = manual_data_out ? data_to_display : hex_num;

bin14_to_bcd4 u_bin_to_bcd (
   .bin(num_to_display),
   .bcd(hex_num)
);

seg7_4digit u_seg7 (
   .clk_50m  (CLOCK_50),
   .value    (sys_data_to_display),
   .dp_enable(dots),
   .seg      (SEG1),
   .sel      (SEL1)
);


// Локальные параметры
reg [7:0] addr = 0;
reg [4:0] len = 0;

reg button_pushed;
reg info_displayed;
reg [31:0] button_counter;
reg [31:0] display_counter;

localparam ST_SWITCH_ADDR = 1'd0;
localparam ST_SWITCH_LEN  = 1'd1;
reg state = ST_SWITCH_ADDR;


always @(posedge CLOCK_50) begin
   // Чтение оптопередачи
   if (rx_ready) begin
      rx_data  <= rx_data_wire;
      rx_width <= rx_width_wire;
      rx_con_fail <= rx_con_fail_wire;
      rx_inv_data <= rx_inv_data_wire;
   end

   // Обработка нажатий
   if (keys_filtered > 0 && display_counter < TICKS_PER_SEC) begin
      keys_latch <= keys_filtered | keys_latch;
      if (button_counter < TICKS_PER_SEC) begin
         button_counter <= button_counter + 1;
      end else begin
         button_pushed <= 1;
      end
   end else begin
      button_pushed  <= 1;
   end
   
   if (button_pushed) begin
      button_counter <= 0;
      keys_latch <= 0;
      button_pushed <= 0;

      case (keys_latch) 
         4'b1000: begin
            display_counter <= info_displayed ? TICKS_PER_SEC : 2 * TICKS_PER_SEC;

            if (state == ST_SWITCH_ADDR) begin
               addr <= addr + len < RX_DATA_WIDTH ? addr + 8'd1 : 8'd0;
            end else begin
               len  <= len < LED_NUM              ? len + 5'd1  : 5'd8;
            end
         end

         4'b0001: begin
            display_counter <= info_displayed ? TICKS_PER_SEC : 2 * TICKS_PER_SEC;

            if (state == ST_SWITCH_ADDR) begin
               addr <= addr > 0 ? addr - 8'd1 : RX_DATA_WIDTH - len;
            end else begin
               len  <= len > 8  ? len - 5'd1  : LED_NUM;
            end
         end

         4'b1001: begin
            display_counter <= 2 * TICKS_PER_SEC;
            state <= ~state;
         end

         default: begin end
      endcase
   end	
   
   // Вывод данных
   if (display_counter > TICKS_PER_SEC) begin
      display_counter <= display_counter - 1;
      manual_data_out <= 1;
      info_displayed  <= 1;
      dots = 4'b1111;

      if (state == ST_SWITCH_ADDR) begin
         data_to_display <= 16'hADDF;  // Add
      end else begin
         data_to_display <= 16'hCEBF;  // LEH
      end
   end
   else if (display_counter > 0) begin
      display_counter <= display_counter - 1;
      manual_data_out <= 0;
      info_displayed  <= 1;
      dots = 4'b1111;

      if (state == ST_SWITCH_ADDR) begin
         num_to_display <= addr;
      end else begin
         num_to_display <= len;
      end
   end 
   else if (rx_con_fail || rx_inv_data) begin
      manual_data_out <= 1;
      info_displayed  <= 0;
      dots = 4'b0000;

      case ({rx_con_fail, rx_inv_data})
         2'b00: data_to_display <= 16'hEEE0;  // EEE0
         2'b01: data_to_display <= 16'hEEE1;  // EEE1
         2'b10: data_to_display <= 16'hEEE2;  // EEE2
         2'b11: data_to_display <= 16'hEEE3;  // EEE3
      endcase
   end
   else begin
      manual_data_out <= 0;
      info_displayed  <= 0;
      dots = 4'b0000;

      case (len)
         8:  data_to_led <= rx_data[addr +: 8];
         9:  data_to_led <= rx_data[addr +: 9];
         10: data_to_led <= rx_data[addr +: 10];
         11: data_to_led <= rx_data[addr +: 11];
         12: data_to_led <= rx_data[addr +: 12];
         13: data_to_led <= rx_data[addr +: 13];
         14: data_to_led <= rx_data[addr +: 14];
         15: data_to_led <= rx_data[addr +: 15];
         16: data_to_led <= rx_data[addr +: 16];
         default: data_to_led <= rx_data[addr +: 8];
      endcase

      num_to_display = data_to_led;
   end
end
endmodule