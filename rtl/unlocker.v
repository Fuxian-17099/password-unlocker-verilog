module unlocker(
    input        clk,
    input        reset_,
    input        mode,
    input        key_valid,
    input  [4:0] key,
    output reg   error,
    output reg   unlock
);

    reg [31:0] password_reg;
    reg [3:0]  password_len;
    reg [31:0] input_reg;
    reg [3:0]  input_len;
    reg        mode_d;
    reg        key_seen;

    always @(posedge clk or negedge reset_) begin
        if (!reset_) begin
            password_reg <= 32'h00000000;
            password_len <= 4'd6;
            input_reg    <= 32'h00000000;
            input_len    <= 4'd0;
            mode_d       <= 1'b0;
            key_seen     <= 1'b0;
            error        <= 1'b0;
            unlock       <= 1'b0;
        end else begin
            error  <= 1'b0;
            unlock <= 1'b0;
            mode_d <= mode;

            if (mode != mode_d) begin
                input_reg <= 32'h00000000;
                input_len <= 4'd0;
                key_seen  <= key_valid;
            end else if (!key_valid) begin
                key_seen <= 1'b0;
            end else if (!key_seen) begin
                key_seen <= 1'b1;

                if (key <= 5'd9) begin
                    if (input_len < 4'd8) begin
                        input_reg <= {input_reg[27:0], key[3:0]};
                        input_len <= input_len + 1'b1;
                    end else begin
                        error <= 1'b1;
                    end
                end else if (key == 5'd10) begin
                    if (!mode) begin
                        if ((input_len >= 4'd6) &&
                            (input_len <= 4'd8)) begin
                            password_reg <= input_reg;
                            password_len <= input_len;
                        end else begin
                            error <= 1'b1;
                        end
                    end else begin
                        if ((input_len == password_len) &&
                            (input_reg == password_reg)) begin
                            unlock <= 1'b1;
                        end else begin
                            error <= 1'b1;
                        end
                    end
                    input_reg <= 32'h00000000;
                    input_len <= 4'd0;
                end else if (key == 5'd11) begin
                    if (input_len != 4'd0) begin
                        input_reg <= {4'b0000, input_reg[31:4]};
                        input_len <= input_len - 1'b1;
                    end
                end else if (key == 5'd12) begin
                    input_reg <= 32'h00000000;
                    input_len <= 4'd0;
                end else begin
                    error <= 1'b1;
                end
            end
        end
    end

endmodule
