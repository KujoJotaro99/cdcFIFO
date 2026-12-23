`include "interface.sv"
`include "pkg.sv"
`include "checker.sv"

// tb_top
module tb_top;

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  import pkg::*;

  localparam WIDTH_P = 8;
  localparam DEPTH_P = 8;

  logic [0:0] s_clk;
  logic [0:0] m_clk;
  logic [0:0] s_rstn;
  logic [0:0] m_rstn;

  axis_if #(
    .WIDTH_P(WIDTH_P)
  ) s_if_inst (
    .aclk(s_clk),
    .arstn(s_rstn)
  );

  axis_if #(
    .WIDTH_P(WIDTH_P)
  ) m_if_inst (
    .aclk(m_clk),
    .arstn(m_rstn)
  );

  fifo_async #(
    .WIDTH_P(WIDTH_P),
    .DEPTH_P(DEPTH_P)
  ) dut_inst (
    .s_clk_i(s_clk),
    .s_rstn_i(s_rstn),
    .s_axis_tdata_i(s_if_inst.axis_tdata),
    .s_axis_tvalid_i(s_if_inst.axis_tvalid),
    .s_axis_tready_o(s_if_inst.axis_tready),
    .m_clk_i(m_clk),
    .m_rstn_i(m_rstn),
    .m_axis_tdata_o(m_if_inst.axis_tdata),
    .m_axis_tvalid_o(m_if_inst.axis_tvalid),
    .m_axis_tready_i(m_if_inst.axis_tready)
  );

  bind dut_inst fifo_checker #(
    .WIDTH_P(WIDTH_P),
    .DEPTH_P(pkg::TB_DEPTH_P)
  ) chk_inst (.*);

  initial begin
    s_clk = 1'b0;
    m_clk = 1'b0;
  end

  always #5 s_clk = ~s_clk;
  always #3.5 m_clk = ~m_clk;

  initial begin
    s_rstn = 1'b0;
    repeat (5) @(posedge s_clk);
    s_rstn = 1'b1;
  end

  initial begin
    m_rstn = 1'b0;
    repeat (5) @(posedge m_clk);
    m_rstn = 1'b1;
  end

  initial begin
    test #(WIDTH_P, pkg::TB_DEPTH_P) t;
    t = new(s_if_inst, m_if_inst);
    t.run();
    $finish;
  end

endmodule
