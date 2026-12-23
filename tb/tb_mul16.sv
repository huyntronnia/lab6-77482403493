`timescale 1ns/1ps
// =============================================================
// Testbench day du cho mul16 (tu Lab 5).
// Driver gui yeu cau lien tuc (giu a, b khi chua duoc nhan), scoreboard
// theo thu tu, backpressure tren resp_ready, kiem tra giao thuc A1-A4,
// do phu chuc nang. In PASS hoac FAIL o cuoi.
// =============================================================
module tb_mul16;
    localparam int W    = 16;
    localparam int N    = 300;   // so phep nhan ngau nhien
    localparam int MAXQ = 16;    // so o cua hang doi ket qua mong doi

    logic           clk = 0;
    logic           rst;
    logic           req_valid, req_ready;
    logic [W-1:0]   a, b;
    logic           resp_valid, resp_ready;
    logic [2*W-1:0] p;

    int          errors = 0;
    int          n_gui  = 0;     // so yeu cau da duoc nhan (driver dem)
    int          n_nhan = 0;     // so ket qua da nhan (scoreboard dem)
    int unsigned r;

    mul16 #(.W(W)) dut (
        .clk(clk), .rst(rst),
        .req_valid(req_valid), .req_ready(req_ready), .a(a), .b(b),
        .resp_valid(resp_valid), .resp_ready(resp_ready), .p(p)
    );

    always #5 clk = ~clk;   // chu ky 10 ns

    // ---------- Driver ----------
    // Dat a, b, req_valid = 1 roi giu nguyen den canh len co req_ready = 1.
    task automatic gui(input logic [W-1:0] x, input logic [W-1:0] y);
        a = x;
        b = y;
        req_valid = 1'b1;
        @(posedge clk);
        while (!req_ready) @(posedge clk);
        #1;
        req_valid = 1'b0;
        r = $urandom;
        a = r[15:0];           // du lieu rac khi req_valid = 0
        b = r[31:16];
        n_gui = n_gui + 1;
    endtask

    task automatic nghi(input int k);
        repeat (k) @(posedge clk);
        if (k > 0) #1;
    endtask

    // ---------- Backpressure ----------
    int unsigned r_bp;
    always @(negedge clk) begin
        r_bp = $urandom;
        resp_ready = (r_bp[1:0] != 2'b00);   // 3/4 so chu ky san sang
    end

    // ---------- Scoreboard, kiem tra giao thuc, do phu ----------
    logic [2*W-1:0] exp_q [0:MAXQ-1];   // hang doi vong
    int             wr = 0, rd = 0;
    logic [2*W-1:0] p_truoc;
    logic           giu_truoc = 1'b0;  // chu ky truoc: resp_valid = 1, resp_ready = 0
    logic           rst_truoc = 1'b1;
    logic           dang_tinh = 1'b0;
    int             cho = 0;
    int cov_bp = 0, cov_cho = 0, cov_b15 = 0, cov_zero = 0, cov_max = 0;

    always @(posedge clk) begin
        if (!rst) begin
            // A4: canh len dau tien sau reset: ranh, chua co ket qua
            if (rst_truoc && !(req_ready && !resp_valid))
                begin errors = errors + 1; if (errors <= 10) $display("LOI A4 t=%0t: sau reset phai co req_ready = 1, resp_valid = 0", $time); end
            // A1: dang bi giu thi phai giu nguyen resp_valid va p
            if (giu_truoc && !(resp_valid && p == p_truoc))
                begin errors = errors + 1; if (errors <= 10) $display("LOI A1 t=%0t: dang bi giu ma resp_valid=%b, p=0x%h (chu ky truoc p=0x%h)", $time, resp_valid, p, p_truoc); end
            // A2: khong nhan yeu cau khi dang giu ket qua
            if (req_ready && resp_valid)
                begin errors = errors + 1; if (errors <= 10) $display("LOI A2 t=%0t: req_ready va resp_valid cung bang 1", $time); end
            // A3: do tre W chu ky
            if (dang_tinh) begin
                if (resp_valid) begin
                    if (cho != W) begin errors = errors + 1; if (errors <= 10) $display("LOI A3 t=%0t: do tre %0d chu ky, dac ta la %0d", $time, cho, W); end
                    dang_tinh = 1'b0;
                end else begin
                    cho = cho + 1;
                end
            end
            // Do phu
            if (resp_valid && !resp_ready) cov_bp  = cov_bp + 1;
            if (req_valid && !req_ready)   cov_cho = cov_cho + 1;
            // Scoreboard: nhan ket qua
            if (resp_valid && resp_ready) begin
                if (rd == wr) begin errors = errors + 1; if (errors <= 10) $display("LOI t=%0t: ket qua thua, khong co yeu cau nao dang cho", $time); end
                else begin
                    if (p !== exp_q[rd % MAXQ]) begin
                        errors = errors + 1;
                        if (errors <= 10) $display("LOI t=%0t: ket qua thu %0d p=0x%h, mong doi 0x%h", $time, rd + 1, p, exp_q[rd % MAXQ]);
                    end
                    rd = rd + 1;
                end
                n_nhan = n_nhan + 1;
            end
            // Scoreboard: nhan yeu cau
            if (req_valid && req_ready) begin
                exp_q[wr % MAXQ] = {{W{1'b0}}, a} * {{W{1'b0}}, b};
                wr = wr + 1;
                cho = 0;
                dang_tinh = 1'b1;
                if (b[W-1])                         cov_b15  = cov_b15 + 1;
                if (a == '0 || b == '0)             cov_zero = cov_zero + 1;
                if (a == {W{1'b1}} && b == {W{1'b1}}) cov_max = cov_max + 1;
            end
            giu_truoc = resp_valid && !resp_ready;
            p_truoc   = p;
        end
        rst_truoc = rst;
    end

    // ---------- Chuong trinh chinh ----------
    int t;
    initial begin
        $dumpfile("sim/dump.vcd");
        $dumpvars(0, tb_mul16);
        rst = 1; req_valid = 0; a = '0; b = '0;
        repeat (3) @(posedge clk);
        #1;
        rst = 0;

        gui(16'd13,    16'd11);
        gui(16'd0,     16'd0);
        gui(16'd1,     16'd1);
        gui(16'hFFFF,  16'hFFFF);
        gui(16'h8000,  16'd2);
        gui(16'd3,     16'h8001);
        gui(16'd12345, 16'd0);
        gui(16'd0,     16'hFFFF);
        repeat (N) begin
            r = $urandom;
            if (r[1:0] == 2'b00) nghi(r[3:2]);   // 1/4 so lan nghi 0..3 chu ky
            r = $urandom;
            gui(r[15:0], r[31:16]);
        end

        t = 0;
        while (n_nhan < n_gui && t < 2000) begin
            @(posedge clk);
            t = t + 1;
        end

        $display("Do phu: backpressure %0d, yeu cau phai cho %0d, b[15]=1 %0d, co so 0 %0d, 0xFFFF x 0xFFFF %0d",
                 cov_bp, cov_cho, cov_b15, cov_zero, cov_max);
        if (cov_bp == 0 || cov_cho == 0 || cov_b15 == 0 || cov_zero == 0 || cov_max == 0)
            begin errors = errors + 1; $display("LOI: THIEU DO PHU, co tinh huong chua duoc thu (so 0 o dong tren)"); end
        if (n_gui != N + 8) begin
            errors = errors + 1;
            $display("LOI: driver moi gui %0d/%0d yeu cau", n_gui, N + 8);
        end
        if (n_nhan != n_gui) begin
            errors = errors + 1;
            $display("LOI: gui %0d yeu cau, nhan %0d ket qua", n_gui, n_nhan);
        end

        if (errors == 0) $display("PASS: tb_mul16 %0d/%0d phep nhan dung", n_nhan, n_gui);
        else             $display("FAIL: tb_mul16 co %0d loi", errors);
        $finish;
    end

    // Chong treo
    initial begin
        #2000000;
        $display("FAIL: het thoi gian (gui %0d, nhan %0d)", n_gui, n_nhan);
        $finish;
    end
endmodule
