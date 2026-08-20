module btn_debounce #(
    parameter integer DEBOUNCE_TICKS = 500_000
)(
    input  wire clk,
    input  wire btn_in,
    output reg  btn_stable = 1'b0,
    output reg  btn_pressed = 1'b0
);

    reg btn_sync = 1'b0;
    reg btn_prev = 1'b0;

    reg [$clog2(DEBOUNCE_TICKS+1)-1:0] cnt = 0;

    always @(posedge clk) begin
        // Синхронизация асинхронного входа кнопки
        btn_sync <= btn_in;

        if (btn_sync == btn_stable) begin
            cnt <= 0;
        end
        else begin
            if (cnt < DEBOUNCE_TICKS) begin
                cnt <= cnt + 1'b1;
            end
            else begin
                btn_stable <= btn_sync;
                cnt <= 0;
            end
        end

        // По умолчанию импульса нет
        btn_pressed <= 1'b0;

        // Импульс на фронте очищенного сигнала
        if (btn_stable && !btn_prev)
            btn_pressed <= 1'b1;

        btn_prev <= btn_stable;
    end

endmodule