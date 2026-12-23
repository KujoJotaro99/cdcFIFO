// checker
module fifo_checker #(
  parameter WIDTH_P = 8,
  parameter DEPTH_P = 8
) (
  input logic [0:0] s_clk_i,
  input logic [0:0] s_rstn_i,
  input logic [WIDTH_P-1:0] s_axis_tdata_i,
  input logic [0:0] s_axis_tvalid_i,
  input logic [0:0] s_axis_tready_o,
  input logic [0:0] m_clk_i,
  input logic [0:0] m_rstn_i,
  input logic [WIDTH_P-1:0] m_axis_tdata_o,
  input logic [0:0] m_axis_tvalid_o,
  input logic [0:0] m_axis_tready_i,
  input logic [$clog2(DEPTH_P):0] wr_ptr_gray_q,
  input logic [$clog2(DEPTH_P):0] rd_ptr_gray_q
);

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  logic [0:0] s_hs;
  logic [0:0] m_hs;
  int wr_cnt;
  int rd_cnt;

  assign s_hs = s_axis_tvalid_i && s_axis_tready_o;
  assign m_hs = m_axis_tvalid_o && m_axis_tready_i;

  always_ff @(posedge s_clk_i) begin
    if (!s_rstn_i) begin
      wr_cnt <= 0;
    end else if (s_hs) begin
      wr_cnt <= wr_cnt + 1;
    end
  end

  always_ff @(posedge m_clk_i) begin
    if (!m_rstn_i) begin
      rd_cnt <= 0;
    end else if (m_hs) begin
      rd_cnt <= rd_cnt + 1;
    end
  end

  // depth assertions
  property p_no_overflow;
    @(posedge s_clk_i) disable iff (!s_rstn_i || !m_rstn_i)
    (wr_cnt - rd_cnt) <= DEPTH_P;
  endproperty
  a_no_overflow: assert property (p_no_overflow)
    else $error("[CHK] Overflow: occ=%0d exceeds DEPTH_P=%0d", wr_cnt - rd_cnt, DEPTH_P);

  property p_no_underflow;
    @(posedge m_clk_i) disable iff (!s_rstn_i || !m_rstn_i)
    wr_cnt >= rd_cnt;
  endproperty
  a_no_underflow: assert property (p_no_underflow)
    else $error("[CHK] Underflow: rd_cnt=%0d exceeds wr_cnt=%0d", rd_cnt, wr_cnt);

  // gray pointer assertions
  property p_wr_gray_onehot;
    @(posedge s_clk_i) disable iff (!s_rstn_i)
    $onehot0(wr_ptr_gray_q ^ $past(wr_ptr_gray_q));
  endproperty
  a_wr_gray_onehot: assert property (p_wr_gray_onehot)
    else $error("[CHK] wr_ptr_gray_q changed more than 1 bit");

  property p_rd_gray_onehot;
    @(posedge m_clk_i) disable iff (!m_rstn_i)
    $onehot0(rd_ptr_gray_q ^ $past(rd_ptr_gray_q));
  endproperty
  a_rd_gray_onehot: assert property (p_rd_gray_onehot)
    else $error("[CHK] rd_ptr_gray_q changed more than 1 bit");

  // axis stability assertions
  property p_m_stable;
    @(posedge m_clk_i) disable iff (!m_rstn_i)
    (m_axis_tvalid_o && !m_axis_tready_i) |=> (m_axis_tvalid_o && $stable(m_axis_tdata_o));
  endproperty
  a_m_stable: assert property (p_m_stable)
    else $error("[CHK] m_axis_tvalid/tdata changed while stalled");

  property p_s_stable;
    @(posedge s_clk_i) disable iff (!s_rstn_i)
    (s_axis_tvalid_i && !s_axis_tready_o) |=> (s_axis_tvalid_i && $stable(s_axis_tdata_i));
  endproperty
  a_s_stable: assert property (p_s_stable)
    else $error("[CHK] s_axis_tvalid/tdata changed while stalled");

  // unknown check
  property p_s_no_x;
    @(posedge s_clk_i) disable iff (!s_rstn_i)
    !$isunknown({s_axis_tvalid_i, s_axis_tready_o});
  endproperty
  a_s_no_x: assert property (p_s_no_x)
    else $error("[CHK] Unknown value on s_axis control signals");

  property p_m_no_x;
    @(posedge m_clk_i) disable iff (!m_rstn_i)
    !$isunknown({m_axis_tvalid_o, m_axis_tready_i});
  endproperty
  a_m_no_x: assert property (p_m_no_x)
    else $error("[CHK] Unknown value on m_axis control signals");

  // coverage
  covergroup cg_wr @(posedge s_clk_i);
    option.per_instance = 1;

    cp_s_hs: coverpoint s_hs iff (s_rstn_i);

    cp_full_stall: coverpoint (s_axis_tvalid_i && !s_axis_tready_o) iff (s_rstn_i) {
      bins stalled = {1'b1};
    }
  endgroup

  covergroup cg_rd @(posedge m_clk_i);
    option.per_instance = 1;

    cp_m_hs: coverpoint m_hs iff (m_rstn_i);

    cp_empty_wait: coverpoint (!m_axis_tvalid_o && m_axis_tready_i) iff (m_rstn_i) {
      bins waiting = {1'b1};
    }
  endgroup

  cg_wr cg_wr_inst = new();
  cg_rd cg_rd_inst = new();

  final begin
    $display("[CHK] Write coverage: %0.2f%%, Read coverage: %0.2f%%", cg_wr_inst.get_inst_coverage(), cg_rd_inst.get_inst_coverage());
  end

endmodule
