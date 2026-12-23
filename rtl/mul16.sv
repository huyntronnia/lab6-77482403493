`timescale 1ns/1ps
// =============================================================
// Bo nhan W x W bit dich-va-cong, giao tiep valid/ready. Dac ta: doc/dac-ta.md
// Ban mul16 cua giang vien cho Lab 6 (tong hop, place and route, DRC/LVS).
// =============================================================
module mul16 #(
    parameter int W = 16
) (
    input  logic           clk,
    input  logic           rst,          // reset dong bo, muc cao
    // phia yeu cau
    input  logic           req_valid,
    output logic           req_ready,
    input  logic [W-1:0]   a,
    input  logic [W-1:0]   b,
    // phia ket qua
    output logic           resp_valid,
    input  logic           resp_ready,
    output logic [2*W-1:0] p
);
    localparam int CW   = (W > 1) ? $clog2(W) : 1;   // so bit cua cnt
    localparam int LAST = W - 1;                     // gia tri cnt o vong cuoi

    typedef enum logic [1:0] {IDLE, CALC, DONE} state_t;
    state_t state, state_next;

    logic [2*W-1:0] acc;      // tong tich luy
    logic [2*W-1:0] mcand;    // so bi nhan, dich trai moi chu ky
    logic [W-1:0]   mplier;   // so nhan, dich phai moi chu ky
    logic [CW-1:0]  cnt;      // dem so vong 0..W-1
    logic [2*W-1:0] tong;     // acc + mcand, dung o nhanh tinh

    // ---------- Bo dieu khien ----------
    always_ff @(posedge clk) begin
        if (rst) state <= IDLE;
        else     state <= state_next;
    end

    always_comb begin
        state_next = state;               // mac dinh: giu nguyen trang thai
        case (state)
            IDLE:    if (req_valid) state_next = CALC;
            CALC:    if (cnt == LAST[CW-1:0]) state_next = DONE;
            DONE:    if (resp_ready) state_next = IDLE;
            default: state_next = IDLE;
        endcase
    end

    // ---------- Datapath ----------
    always_comb begin
        if (mplier[0]) tong = acc + mcand;
    end

    always_ff @(posedge clk) begin
        if (state == IDLE && req_valid) begin
            acc    <= '0;
            mcand  <= {{W{1'b0}}, a};
            mplier <= b;
            cnt    <= '0;
        end else if (state == CALC) begin
            if (mplier[0]) acc <= tong;
            mcand  <= mcand << 1;
            mplier <= mplier >> 1;
            cnt    <= cnt + 1'b1;
        end
    end

    // ---------- Ngo ra ----------
    assign req_ready  = (state == IDLE);
    assign resp_valid = (state == DONE);
    assign p          = acc;
endmodule
