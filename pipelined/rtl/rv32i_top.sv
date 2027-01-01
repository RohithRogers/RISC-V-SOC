// ============================================================================
// RV32I 5-Stage Pipelined Processor Top Module
// Stages: IF -> ID -> EX -> MEM -> WB
//
// Features:
//   - Full data forwarding (EX→EX, MEM→EX)
//   - Load-use hazard detection with 1-cycle stall
//   - Branch/jump resolution in EX with IF/ID flush
//   - Trap handling (ID-stage decode traps, MEM-stage data faults)
//   - CSR read in EX, CSR write committed in MEM
//   - MRET support
// ============================================================================
module rv32i_top (
    input  logic        clk,
    input  logic        rst_n,
    output logic [31:0] instruction
);

    // ---- Writeback select encoding (used by wb_sel mux) --------------------
    localparam [2:0] WB_ALU   = 3'd0,
                     WB_LOAD  = 3'd1,
                     WB_PC4   = 3'd2,
                     WB_IMM   = 3'd3,
                     WB_CSR   = 3'd4,
                     WB_AUIPC = 3'd5;

    // ========================================================================
    //  STAGE 1 — INSTRUCTION FETCH 1 & 2 (IF1 / IF2)
    //  Synchronous instr_mem read (Scheme 2):
    //  IF1: program_counter drives pc_if1 to instr_mem.addr
    //  IF2: instr_mem registers address and outputs instruction_if2 & if2_fault
    //       pc_if2 pipeline register tracks the PC corresponding to the fetch.
    //       A skid register preserves the fetched instruction if ID stalls.
    // ========================================================================
    logic [31:0] pc_if1, next_pc_if1;
    logic        if1_en;
    logic        if2_flush;
    logic [31:0] pc_if2;
    logic [31:0] instruction_if2;
    logic        if2_fault;
    logic        valid_if2;

    program_counter pc_inst (
        .clk        (clk),
        .rst_n      (rst_n),
        .next_pc    (next_pc_if1),
        .current_pc (pc_if1)
    );

    instr_mem instr_mem_inst (
        .clk          (clk),
        .rst_n        (rst_n),
        .enable       (if1_en),
        .addr         (pc_if1),
        .instruction  (instruction_if2),
        .access_fault (if2_fault)
    );

    // IF1 -> IF2 pipeline register (tracks PC and valid bit)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_if2    <= 32'd0;
            valid_if2 <= 1'b0;
        end else if (if2_flush) begin
            pc_if2    <= 32'd0;
            valid_if2 <= 1'b0;
        end else if (if1_en) begin
            pc_if2    <= pc_if1;
            valid_if2 <= 1'b1;
        end
    end

    // Instruction output port of core
    assign instruction = instruction_if2;

    // IF2 skid buffer: when ID stalls, IF2 captures and holds the instruction
    // arriving from instr_mem so it is not lost when instr_mem output changes.
    logic        skid_valid;
    logic [31:0] skid_pc;
    logic [31:0] skid_instr;
    logic        skid_fault;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || if2_flush) begin
            skid_valid <= 1'b0;
            skid_pc    <= 32'd0;
            skid_instr <= 32'd0;
            skid_fault <= 1'b0;
        end else if (stall) begin
            if (!skid_valid) begin
                skid_valid <= valid_if2;
                skid_pc    <= pc_if2;
                skid_instr <= instruction_if2;
                skid_fault <= if2_fault;
            end
        end else begin
            skid_valid <= 1'b0;
        end
    end

    logic [31:0] muxed_if2_pc;
    logic [31:0] muxed_if2_instr;
    logic        muxed_if2_fault;
    logic        muxed_if2_valid;

    assign muxed_if2_pc    = skid_valid ? skid_pc    : pc_if2;
    assign muxed_if2_instr = skid_valid ? skid_instr : instruction_if2;
    assign muxed_if2_fault = skid_valid ? skid_fault : if2_fault;
    assign muxed_if2_valid = skid_valid ? 1'b1       : valid_if2;

    // ========================================================================
    //  IF2/ID PIPELINE REGISTER
    // ========================================================================
    logic        valid_id, id_fault;
    logic        id_en, id_flush;
    logic [31:0] pc_id, instr_id;

    if_id if_id_inst (
        .clk                          (clk),
        .rst_n                        (rst_n),
        .pc_in                        (muxed_if2_pc),
        .instruction_in               (muxed_if2_instr),
        .instruction_access_fault_in  (muxed_if2_fault),
        .valid_in                     (muxed_if2_valid),
        .enable                       (id_en),
        .flush                        (id_flush),
        .pc_out                       (pc_id),
        .instruction_out              (instr_id),
        .instruction_access_fault_out (id_fault),
        .valid_out                    (valid_id)
    );

    // ========================================================================
    //  STAGE 2 — INSTRUCTION DECODE (ID)
    // ========================================================================
    logic [3:0]  aluop_id;
    logic [4:0]  rs1_id, rs2_id, rd_id;
    logic [6:0]  opcode_id;
    logic [31:0] r1_id, r2_id, imm_id;
    logic        rw_id, mr_id, mw_id, br_id, jmp_id, as_id, jalr_id;
    logic        iv_id, ecall_id, ebreak_id, mret_id, csr_id, m_ext_id;
    logic [2:0]  wb_id;

    decoder dec (
        .instruction       (instr_id),
        .alu_op            (aluop_id),
        .rs1               (rs1_id),
        .rs2               (rs2_id),
        .rd                (rd_id),
        .opcode            (opcode_id),
        .reg_write         (rw_id),
        .mem_write         (mw_id),
        .mem_read          (mr_id),
        .branch            (br_id),
        .jump              (jmp_id),
        .mem_to_reg        (),            // unused in pipelined; wb_sel replaces it
        .alu_src           (as_id),
        .jalr              (jalr_id),
        .instruction_valid (iv_id),
        .ecall             (ecall_id),
        .ebreak            (ebreak_id),
        .mret              (mret_id),
        .csr_access        (csr_id),
        .is_m_ext          (m_ext_id)
    );

    imm_gen ig (
        .instruction (instr_id),
        .imm         (imm_id)
    );

    // --- Writeback port wires (from WB stage, declared ahead for reg file) --
    logic        valid_wb, rw_wb;
    logic [4:0]  rd_wb;
    logic [31:0] wb_data;

    register_file reg_file_inst (
        .clk        (clk),
        .rst_n      (rst_n),
        .reg_write  (valid_wb && rw_wb),
        .rs1        (rs1_id),
        .rs2        (rs2_id),
        .rd         (rd_wb),
        .write_data (wb_data),
        .read_data1 (r1_id),
        .read_data2 (r2_id)
    );

    // --- Writeback-select encoding in ID ------------------------------------
    always_comb begin
        case (opcode_id)
            7'b0000011:                wb_id = WB_LOAD;  // Load
            7'b1101111, 7'b1100111:    wb_id = WB_PC4;   // JAL / JALR
            7'b0110111:                wb_id = WB_IMM;   // LUI
            7'b0010111:                wb_id = WB_AUIPC; // AUIPC
            default:                   wb_id = csr_id ? WB_CSR : WB_ALU;
        endcase
    end

    // ========================================================================
    //  ID/EX PIPELINE REGISTER
    // ========================================================================
    logic        valid_ex, rw_ex, mr_ex, mw_ex, as_ex;
    logic        br_ex, jmp_ex, jalr_ex, csr_ex, csrw_ex, mret_ex, m_ext_ex;
    logic [31:0] pc_ex, pc4_ex, a_ex, b_ex, imm_ex;
    logic [4:0]  rs1_ex, rs2_ex, rd_ex;
    logic [3:0]  aluop_ex;
    logic [2:0]  f3_ex, wb_ex;
    logic [11:0] ca_ex;

    // Hazard / control forward declarations
    logic        stall, redirect_ex, trap_valid;
    logic        m_stall;

    id_ex idex (
        .clk            (clk),
        .rst_n          (rst_n),
        .enable         (!m_stall),
        .flush          ((stall && !m_stall) || redirect_ex || trap_valid),

        // ---- Data in (from ID) ----
        .valid_in       (valid_id),
        .pc_in          (pc_id),
        .pc_plus_4_in   (pc_id + 32'd4),
        .rs1_value_in   (r1_id),
        .rs2_value_in   (r2_id),
        .immediate_in   (imm_id),
        .rs1_in         (rs1_id),
        .rs2_in         (rs2_id),
        .rd_in          (rd_id),
        .alu_op_in      (aluop_id),
        .funct3_in      (instr_id[14:12]),
        .csr_addr_in    (instr_id[31:20]),
        .reg_write_in   (rw_id),
        .mem_read_in    (mr_id),
        .mem_write_in   (mw_id),
        .alu_src_in     (as_id),
        .branch_in      (br_id),
        .jump_in        (jmp_id),
        .jalr_in        (jalr_id),
        .wb_sel_in      (wb_id),
        .csr_access_in  (csr_id),
        .csr_write_in   (csr_id),
        .mret_in        (mret_id),
        .is_m_ext_in    (m_ext_id),

        // ---- Data out (to EX) ----
        .valid_out      (valid_ex),
        .pc_out         (pc_ex),
        .pc_plus_4_out  (pc4_ex),
        .rs1_value_out  (a_ex),
        .rs2_value_out  (b_ex),
        .immediate_out  (imm_ex),
        .rs1_out        (rs1_ex),
        .rs2_out        (rs2_ex),
        .rd_out         (rd_ex),
        .alu_op_out     (aluop_ex),
        .funct3_out     (f3_ex),
        .csr_addr_out   (ca_ex),
        .reg_write_out  (rw_ex),
        .mem_read_out   (mr_ex),
        .mem_write_out  (mw_ex),
        .alu_src_out    (as_ex),
        .branch_out     (br_ex),
        .jump_out       (jmp_ex),
        .jalr_out       (jalr_ex),
        .wb_sel_out     (wb_ex),
        .csr_access_out (csr_ex),
        .csr_write_out  (csrw_ex),
        .mret_out       (mret_ex),
        .is_m_ext_out   (m_ext_ex)
    );

    // ========================================================================
    //  STAGE 3 — EXECUTE (EX)
    // ========================================================================

    // --- Forwarding muxes ---------------------------------------------------
    //  Priority:  MEM-stage result (EX/MEM)  >  WB-stage result (MEM/WB)
    //  Only forward from non-load instructions in MEM (loads aren't ready yet;
    //  the stall unit prevents the load-use case from reaching here).

    // Forward declarations for MEM-stage signals needed by the forwarding mux
    logic        valid_mem, rw_mem, mr_mem;
    logic [4:0]  rd_mem;
    logic [31:0] alu_mem;

    logic [31:0] fa, fb;           // forwarded rs1 / rs2 values
    logic [31:0] mem_forward_data; // MEM-stage value selected for write-back
    logic [31:0] opb;              // ALU operand B (after alu_src mux)
    logic [31:0] basic_alu_result;
    logic [31:0] alu_ex;           // Final EX execution result (ALU or M-extension)
    logic [31:0] target_ex;        // branch / jump target PC
    logic        bt_ex;            // branch taken flag

    // CSR-related EX signals
    logic [31:0] csrrdata_ex;      // CSR read data (from CSR file, read port)
    logic [31:0] csrwdata_ex;      // CSR write data (computed)
    logic [31:0] csr_source_ex;    // CSR source operand
    logic        csr_ok_ex;        // CSR address supported
    logic        csr_req_ex;       // CSR write actually requested

    always_comb begin
        // Forward the value selected by the write-back mux.  A MEM-stage
        // producer can be LUI/AUIPC/JAL/CSR, not only an ALU operation.
        case (wb_mem)
            WB_PC4:   mem_forward_data = pc4_mem;
            WB_IMM:   mem_forward_data = imm_mem;
            WB_CSR:   mem_forward_data = csrrdata_mem;
            WB_AUIPC: mem_forward_data = (pc4_mem - 32'd4) + imm_mem;
            default:  mem_forward_data = alu_mem;
        endcase

        // Default: use values from ID/EX register
        fa = a_ex;
        fb = b_ex;

        // Forward from MEM stage (EX/MEM register output — non-load only)
        if (valid_mem && rw_mem && !mr_mem && rd_mem != 5'd0 && rd_mem == rs1_ex)
            fa = mem_forward_data;
        else if (valid_wb && rw_wb && rd_wb != 5'd0 && rd_wb == rs1_ex)
            fa = wb_data;

        if (valid_mem && rw_mem && !mr_mem && rd_mem != 5'd0 && rd_mem == rs2_ex)
            fb = mem_forward_data;
        else if (valid_wb && rw_wb && rd_wb != 5'd0 && rd_wb == rs2_ex)
            fb = wb_data;

        // ALU operand B: immediate or forwarded rs2
        opb = as_ex ? imm_ex : fb;

        // CSR operation logic
        csr_source_ex = f3_ex[2] ? {27'd0, rs1_ex} : fa;
        csrwdata_ex   = csrrdata_ex;   // default: pass-through
        csr_req_ex    = 1'b0;

        case (f3_ex)
            3'b001, 3'b101: begin  // CSRRW / CSRRWI
                csr_req_ex  = 1'b1;
                csrwdata_ex = csr_source_ex;
            end
            3'b010, 3'b110: begin  // CSRRS / CSRRSI
                csr_req_ex  = (csr_source_ex != 32'd0);
                csrwdata_ex = csrrdata_ex | csr_source_ex;
            end
            3'b011, 3'b111: begin  // CSRRC / CSRRCI
                csr_req_ex  = (csr_source_ex != 32'd0);
                csrwdata_ex = csrrdata_ex & ~csr_source_ex;
            end
            default: ;
        endcase
    end

    // --- ALU ----------------------------------------------------------------
    alu al (
        .alu_op    (aluop_ex),
        .operand_a (fa),
        .operand_b (opb),
        .result    (basic_alu_result)
    );

    // ========================================================================
    //  RV32M EXTENSION EXECUTION UNITS (Multiplier & Divider)
    // ========================================================================
    logic        mul_start, mul_done;
    logic        is_signed_a, is_signed_b;
    logic [31:0] product_lower, product_upper;

    logic        div_start, div_done;
    logic        div_is_signed;
    logic [31:0] div_quotient, div_remainder;

    logic [31:0] m_result;
    logic        m_done;

    // Decode M operation from funct3
    // 3'b000: MUL    (signed * signed -> lower)
    // 3'b001: MULH   (signed * signed -> upper)
    // 3'b010: MULHSU (signed * unsigned -> upper)
    // 3'b011: MULHU  (unsigned * unsigned -> upper)
    // 3'b100: DIV    (signed / signed)
    // 3'b101: DIVU   (unsigned / unsigned)
    // 3'b110: REM    (signed % signed)
    // 3'b111: REMU   (unsigned % unsigned)
    logic is_div_op;
    assign is_div_op = f3_ex[2];

    always_comb begin
        is_signed_a = 1'b0;
        is_signed_b = 1'b0;
        div_is_signed = 1'b0;
        case (f3_ex)
            3'b000: begin is_signed_a = 1'b1; is_signed_b = 1'b1; end // MUL
            3'b001: begin is_signed_a = 1'b1; is_signed_b = 1'b1; end // MULH
            3'b010: begin is_signed_a = 1'b1; is_signed_b = 1'b0; end // MULHSU
            3'b011: begin is_signed_a = 1'b0; is_signed_b = 1'b0; end // MULHU
            3'b100: div_is_signed = 1'b1;                              // DIV
            3'b101: div_is_signed = 1'b0;                              // DIVU
            3'b110: div_is_signed = 1'b1;                              // REM
            3'b111: div_is_signed = 1'b0;                              // REMU
        endcase
    end

    // Multi-cycle control FSM in EX
    typedef enum logic [1:0] {
        M_IDLE,
        M_BUSY,
        M_DONE
    } m_state_t;

    m_state_t m_state;

    // Stable input registers for M-units to hold operands across stall cycles
    logic [31:0] m_op_a, m_op_b;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_state   <= M_IDLE;
            mul_start <= 1'b0;
            div_start <= 1'b0;
            m_op_a    <= 32'd0;
            m_op_b    <= 32'd0;
        end else begin
            mul_start <= 1'b0;
            div_start <= 1'b0;

            case (m_state)
                M_IDLE: begin
                    // Trigger multi-cycle unit if an M-instruction enters EX.
                    if (valid_ex && m_ext_ex && !trap_valid && !redirect_ex) begin
                        m_state   <= M_BUSY;
                        m_op_a    <= fa;
                        m_op_b    <= fb;
                        if (is_div_op)
                            div_start <= 1'b1;
                        else
                            mul_start <= 1'b1;
                    end
                end

                M_BUSY: begin
                    if (trap_valid || redirect_ex) begin
                        m_state <= M_IDLE;
                    end else if (m_done) begin
                        m_state <= M_IDLE;
                    end
                end

                default: m_state <= M_IDLE;
            endcase
        end
    end

    // Use current forwarded values when pulsing start in IDLE, or held
    // registers during BUSY.
    logic [31:0] m_in_a, m_in_b;
    assign m_in_a = (m_state == M_IDLE) ? fa : m_op_a;
    assign m_in_b = (m_state == M_IDLE) ? fb : m_op_b;

    // Instantiate Multiplier (Booth Radix-8)
    booth mul_inst (
        .clk           (clk),
        .reset         (!rst_n),
        .start         (mul_start),
        .is_signed_a   (is_signed_a),
        .is_signed_b   (is_signed_b),
        .multiplicand  (m_in_a),
        .multiplier    (m_in_b),
        .product_lower (product_lower),
        .product_upper (product_upper),
        .done          (mul_done)
    );

    // Instantiate Divider (Radix-2 Digit Recurrence)
    divider div_inst (
        .clk           (clk),
        .reset         (!rst_n),
        .start         (div_start),
        .is_signed     (div_is_signed),
        .dividend      (m_in_a),
        .divisor       (m_in_b),
        .quotient      (div_quotient),
        .remainder     (div_remainder),
        .done          (div_done)
    );

    assign m_done = is_div_op ? div_done : mul_done;

    // m_stall asserts while an M-instruction is executing in EX until completion
    assign m_stall = valid_ex && m_ext_ex && !(m_state == M_BUSY && m_done);

    // Select M-result
    always_comb begin
        case (f3_ex)
            3'b000:  m_result = product_lower;
            3'b001,
            3'b010,
            3'b011:  m_result = product_upper;
            3'b100,
            3'b101:  m_result = div_quotient;
            3'b110,
            3'b111:  m_result = div_remainder;
            default: m_result = 32'd0;
        endcase
    end

    // Final EX execution result
    assign alu_ex = m_ext_ex ? m_result : basic_alu_result;

    // --- Branch / Jump resolver ---------------------------------------------
    branch_decoder bd (
        .branch     (br_ex),
        .jump       (jmp_ex),
        .jalr       (jalr_ex),
        .current_pc (pc_ex),
        .immediate  (imm_ex),
        .rs1_value  (fa),
        .rs2_value  (fb),
        .funct3     (f3_ex),
        .next_pc    (target_ex),
        .branch_taken (bt_ex)
    );

    // Redirect when a branch is taken, a jump executes, or MRET
    assign redirect_ex = valid_ex && (mret_ex || jmp_ex || (br_ex && bt_ex));

    // ========================================================================
    //  EX/MEM PIPELINE REGISTER
    // ========================================================================
    logic        mw_mem, csr_mem, csrw_mem, mret_mem;
    logic [31:0] pc_mem, pc4_mem, store_mem, imm_mem;
    logic [31:0] csrwdata_mem, csrrdata_mem;
    logic [2:0]  f3_mem, wb_mem;
    logic [11:0] ca_mem;

    ex_mem exmem (
        .clk               (clk),
        .rst_n             (rst_n),
        .flush             (trap_valid || m_stall),

        // ---- Data in (from EX) ----
        .valid_in          (valid_ex && !m_stall),
        .pc_in             (pc_ex),
        .pc_plus_4_in      (pc4_ex),
        .alu_result_in     (alu_ex),
        .store_data_in     (fb),
        .immediate_in      (imm_ex),
        .rd_in             (rd_ex),
        .funct3_in         (f3_ex),
        .csr_addr_in       (ca_ex),
        .csr_write_data_in (csrwdata_ex),
        .csr_read_data_in  (csrrdata_ex),
        .reg_write_in      (rw_ex),
        .mem_read_in       (mr_ex),
        .mem_write_in      (mw_ex),
        .wb_sel_in         (wb_ex),
        .csr_access_in     (csr_ex),
        .csr_write_in      (csrw_ex && csr_req_ex),
        .mret_in           (mret_ex),

        // ---- Data out (to MEM) ----
        .valid_out          (valid_mem),
        .pc_out             (pc_mem),
        .pc_plus_4_out      (pc4_mem),
        .alu_result_out     (alu_mem),
        .store_data_out     (store_mem),
        .immediate_out      (imm_mem),
        .rd_out             (rd_mem),
        .funct3_out         (f3_mem),
        .csr_addr_out       (ca_mem),
        .csr_write_data_out (csrwdata_mem),
        .csr_read_data_out  (csrrdata_mem),
        .reg_write_out      (rw_mem),
        .mem_read_out       (mr_mem),
        .mem_write_out      (mw_mem),
        .wb_sel_out         (wb_mem),
        .csr_access_out     (csr_mem),
        .csr_write_out      (csrw_mem),
        .mret_out           (mret_mem)
    );

    // ========================================================================
    //  STAGE 4 — MEMORY ACCESS (MEM)
    //  Synchronous data_memory read (Scheme A):
    //  data_memory receives address, read enable, and funct3 from EX stage
    //  (alu_ex, mr_ex, f3_ex) clocked on posedge clk.
    //  During MEM stage, read_data is valid synchronously.
    //  Write operations sample in MEM stage (alu_mem, store_mem, mw_mem).
    // ========================================================================
    logic [31:0] load_mem;
    logic        dfault_mem;

    data_memory data_mem_inst (
        .clk          (clk),
        .rst_n        (rst_n),

        // Write port (MEM stage)
        .mem_write    (valid_mem && mw_mem),
        .write_funct3 (f3_mem),
        .write_addr   (alu_mem),
        .write_data   (store_mem),

        // Synchronous read port (EX stage address clocked to MEM stage data)
        .mem_read     (valid_ex && mr_ex),
        .read_funct3  (f3_ex),
        .read_addr    (alu_ex),

        .read_data    (load_mem),
        .access_fault (dfault_mem)
    );

    // ---- Trap detection (ID decode traps + MEM data faults) ----------------
    logic        trap_id, trap_mem;
    logic [31:0] trapvec, mepc, tcause, tvalue;

    always_comb begin
        // ID-stage traps: instruction access fault, illegal insn, ecall, ebreak
        trap_id  = valid_id && (id_fault || !iv_id || ecall_id || ebreak_id);
        // MEM-stage traps: data memory access fault
        trap_mem = valid_mem && dfault_mem;
        // Global trap valid
        trap_valid = trap_id || trap_mem;

        // Determine trap cause and value
        tcause = 32'd0;
        tvalue = 32'd0;
        if (trap_mem) begin
            tcause = mr_mem ? (alu_mem[1:0] ? 32'd4 : 32'd5)   // load  misaligned / fault
                            : (alu_mem[1:0] ? 32'd6 : 32'd7);  // store misaligned / fault
            tvalue = alu_mem;
        end else if (id_fault) begin
            tcause = 32'd1;           // instruction access fault
            tvalue = pc_id;
        end else if (!iv_id) begin
            tcause = 32'd2;           // illegal instruction
            tvalue = instr_id;
        end else if (ecall_id) begin
            tcause = 32'd11;          // environment call from M-mode
        end else if (ebreak_id) begin
            tcause = 32'd3;           // breakpoint
        end
    end

    // ---- CSR file (split read/write ports for pipeline) --------------------
    //   Read  port: addressed by EX-stage CSR addr (ca_ex) → csrrdata_ex
    //   Write port: addressed by MEM-stage CSR addr (ca_mem)
    machine_csrs csrfile (
        .clk              (clk),
        .rst_n            (rst_n),
        .csr_read_addr    (ca_ex),
        .csr_write_addr   (ca_mem),
        .csr_write_enable (valid_mem && csr_mem && csrw_mem && !trap_valid),
        .csr_write_data   (csrwdata_mem),
        .csr_read_data    (csrrdata_ex),
        .csr_supported    (csr_ok_ex),
        .trap_valid       (trap_valid),
        .trap_pc          (trap_mem ? pc_mem : pc_id),
        .trap_cause       (tcause),
        .trap_value       (tvalue),
        .mret             (valid_mem && mret_mem),
        .trap_vector      (trapvec),
        .mepc             (mepc)
    );

    // ========================================================================
    //  MEM/WB PIPELINE REGISTER
    // ========================================================================
    logic [31:0] pc4_wb, alu_wb, load_wb, imm_wb, csr_wb;
    logic [2:0]  ws_wb;

    mem_wb memwb (
        .clk               (clk),
        .rst_n             (rst_n),
        .flush             (1'b0),

        // ---- Data in (from MEM) ----
        .valid_in          (valid_mem && !trap_mem),
        .pc_plus_4_in      (pc4_mem),
        .alu_result_in     (alu_mem),
        .load_data_in      (load_mem),
        .immediate_in      (imm_mem),
        .csr_read_data_in  (csrrdata_mem),
        .rd_in             (rd_mem),
        .wb_sel_in         (wb_mem),
        .reg_write_in      (rw_mem),

        // ---- Data out (to WB) ----
        .valid_out          (valid_wb),
        .pc_plus_4_out      (pc4_wb),
        .alu_result_out     (alu_wb),
        .load_data_out      (load_wb),
        .immediate_out      (imm_wb),
        .csr_read_data_out  (csr_wb),
        .rd_out             (rd_wb),
        .wb_sel_out         (ws_wb),
        .reg_write_out      (rw_wb)
    );

    // ========================================================================
    //  STAGE 5 — WRITE BACK (WB)
    // ========================================================================
    always_comb begin
        case (ws_wb)
            WB_LOAD:  wb_data = load_wb;
            WB_PC4:   wb_data = pc4_wb;
            WB_IMM:   wb_data = imm_wb;
            WB_CSR:   wb_data = csr_wb;
            WB_AUIPC: wb_data = (pc4_wb - 32'd4) + imm_wb; // PC + immediate
            default:  wb_data = alu_wb;   // WB_ALU
        endcase
    end

    // ========================================================================
    //  HAZARD / STALL / FLUSH CONTROL
    // ========================================================================

    // Load-use hazard: stall IF and ID for one cycle when the EX stage holds
    // a load whose rd is needed by the instruction currently in ID.
    logic stall_load_use;
    assign stall_load_use = valid_id && valid_ex && mr_ex && (rd_ex != 5'd0) &&
                   (  (rs1_id == rd_ex && opcode_id != 7'b0110111    // not LUI
                                       && opcode_id != 7'b0010111    // not AUIPC
                                       && opcode_id != 7'b1101111)   // not JAL
                   || (rs2_id == rd_ex && (opcode_id == 7'b0110011   // R-type
                                        || opcode_id == 7'b0100011   // Store
                                        || opcode_id == 7'b1100011)) // Branch
                   );

    // Total stall combines load-use stall and multi-cycle M-extension execution stall
    assign stall = stall_load_use || m_stall;

    // Stage enables: freeze PC, IF1, and IF2 on stall
    assign if1_en = !stall;
    assign if2_en = !stall;
    assign id_en  = !stall;

    // Stage flushes: kill in-flight fetch stages on redirect or trap
    // With 2-stage IF (Scheme 2), both IF2 and ID contain instructions that
    // were fetched sequentially after the branch/jump/trap PC; both must be flushed.
    assign if2_flush = trap_valid || redirect_ex;
    assign id_flush  = trap_valid || redirect_ex;

    // ---- Next-PC mux (priority: trap > redirect > stall > PC+4) -----------
    always_comb begin
        next_pc_if1 = pc_if1 + 32'd4;          // default: sequential

        if (stall)
            next_pc_if1 = pc_if1;              // hold current PC

        if (redirect_ex)
            next_pc_if1 = mret_ex ? mepc : target_ex;

        if (trap_valid)
            next_pc_if1 = trapvec;             // highest priority
    end

endmodule
