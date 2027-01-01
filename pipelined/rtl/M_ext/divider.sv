module divider (
    input  logic clk,
    input  logic reset,
    input  logic start,
    input  logic is_signed,
    input  logic [31:0] dividend,
    input  logic [31:0] divisor,
    output logic [31:0] quotient,
    output logic [31:0] remainder,
    output logic done
);
    typedef enum logic [1:0] {
        IDLE,
        CALC,
        DONE
    } state_t;

    state_t state;

    logic [32:0] partial_remainder;
    logic [31:0] quotient_work;
    logic [31:0] divisor_magnitude;
    logic [31:0] original_dividend;
    logic [5:0] count;
    logic quotient_negative;
    logic dividend_negative;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            partial_remainder <= 33'd0;
            quotient_work <= 32'd0;
            divisor_magnitude <= 32'd0;
            original_dividend <= 32'd0;
            count <= 6'd0;
            quotient_negative <= 1'b0;
            dividend_negative <= 1'b0;
            quotient <= 32'd0;
            remainder <= 32'd0;
            done <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        partial_remainder <= 33'd0;
                        if (is_signed && dividend[31]) begin
                            quotient_work <= -dividend;
                        end else begin
                            quotient_work <= dividend;
                        end
                        if (is_signed && divisor[31]) begin
                            divisor_magnitude <= -divisor;
                        end else begin
                            divisor_magnitude <= divisor;
                        end
                        original_dividend <= dividend;
                        quotient_negative <= is_signed && (dividend[31] ^ divisor[31]);
                        dividend_negative <= is_signed && dividend[31];
                        count <= 6'd0;
                        state <= CALC;
                    end
                end

                CALC: begin
                    if (count < 6'd32) begin
                        if ({partial_remainder[31:0], quotient_work[31]} >=
                            {1'b0, divisor_magnitude}) begin
                            partial_remainder <=
                                {partial_remainder[31:0], quotient_work[31]} -
                                {1'b0, divisor_magnitude};
                            quotient_work <= {quotient_work[30:0], 1'b1};
                        end else begin
                            partial_remainder <=
                                {partial_remainder[31:0], quotient_work[31]};
                            quotient_work <= {quotient_work[30:0], 1'b0};
                        end
                        count <= count + 1'b1;
                    end else begin
                        if (divisor_magnitude == 32'd0) begin
                            quotient <= 32'hFFFF_FFFF;
                            remainder <= original_dividend;
                        end else begin
                            if (quotient_negative) begin
                                quotient <= -quotient_work;
                            end else begin
                                quotient <= quotient_work;
                            end
                            if (dividend_negative) begin
                                remainder <= -partial_remainder[31:0];
                            end else begin
                                remainder <= partial_remainder[31:0];
                            end
                        end
                        state <= DONE;
                    end
                end

                DONE: begin
                    done <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                    done <= 1'b0;
                end
            endcase
        end
    end
endmodule
