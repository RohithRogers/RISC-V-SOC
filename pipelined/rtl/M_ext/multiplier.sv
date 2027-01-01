
module booth (
    input  logic clk,
    input  logic reset,
    input  logic start,
    input  logic is_signed_a,
    input  logic is_signed_b,
    input  logic [31:0] multiplicand,
    input  logic [31:0] multiplier,
    output logic [31:0] product_lower,
    output logic [31:0] product_upper,
    output logic done
);

    typedef enum logic [1:0] {
        IDLE,
        CALC,
        DONE
    } state_t;

    state_t state;

    logic signed [34:0] A;
    logic signed [34:0] M;

    logic [32:0] Q;
    logic Q_1;

    logic [3:0] count;

    logic signed [34:0] pp;
    logic signed [34:0] a_sum;

    logic signed [68:0] shift_temp;

    always_comb begin
        pp = 35'sd0;
        case ({Q[2:0], Q_1})
            4'b0000, 4'b1111: pp = 35'sd0;
            4'b0001, 4'b0010: pp = M;
            4'b0011, 4'b0100: pp = M <<< 1;
            4'b0101, 4'b0110: pp = M + (M <<< 1);
            4'b0111:          pp = M <<< 2;
            4'b1000:          pp = -(M <<< 2);
            4'b1001, 4'b1010: pp = -(M + (M <<< 1));
            4'b1011, 4'b1100: pp = -(M <<< 1);
            4'b1101, 4'b1110: pp = -M;
            default: pp = 35'sd0;
        endcase
    end

    always_comb begin
        a_sum = A + pp;
        shift_temp = $signed({a_sum, Q, Q_1}) >>> 3;
    end

    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin
            state <= IDLE;
            A <= '0;
            M <= '0;
            Q <= '0;
            Q_1 <= 1'b0;
            count <= '0;
            product_lower <= '0;
            product_upper <= '0;
        end

        else begin
            case (state)
                IDLE: begin

                    if (start) begin
                        A <= 35'sd0;
                        Q_1 <= 1'b0;
                        count <= 4'd0;
                        if (is_signed_a) M <= {{3{multiplicand[31]}},multiplicand};
                        else M <= {3'b000, multiplicand};

                        if (is_signed_b) Q <= {multiplier[31], multiplier};
                        else Q <= {1'b0, multiplier};

                        state <= CALC;
                    end
                end

                CALC: begin
                    if (count < 4'd11) begin
                        A   <= shift_temp[68:34];
                        Q   <= shift_temp[33:1];
                        Q_1 <= shift_temp[0];
                        count <= count + 1'b1;
                    end
                    else begin
                        product_lower <= Q[31:0];
                        product_upper <= {
                            A[30:0],
                            Q[32]
                        };
                        state <= DONE;
                    end
                end

                DONE: state <= IDLE;                
                default: state <= IDLE;
            endcase
        end
    end
    assign done = (state == DONE);
endmodule
