module fifo_async #(
  parameter WIDTH_P = 8,
  parameter DEPTH_P = 16
) (
  // write stream
  input logic [0:0] s_clk_i,
  input logic [0:0] s_rstn_i,
  input logic [WIDTH_P-1:0] s_axis_tdata_i,
  input logic [0:0] s_axis_tvalid_i,
  output logic [0:0] s_axis_tready_o,

  // read stream
  input logic [0:0] m_clk_i,
  input logic [0:0] m_rstn_i,
  output logic [WIDTH_P-1:0] m_axis_tdata_o,
  output logic [0:0] m_axis_tvalid_o,
  input logic [0:0] m_axis_tready_i
);
  timeunit 1ns;
  timeprecision 1ps;

  localparam ADDR_WIDTH_P = $clog2(DEPTH_P);
  localparam PTR_WIDTH_P = ADDR_WIDTH_P + 1;

  logic [WIDTH_P-1:0] mem_q [DEPTH_P-1:0];

  logic [0:0] wr_en_l;
  logic [0:0] rd_en_l;

  logic [PTR_WIDTH_P-1:0] wr_ptr_q;
  logic [PTR_WIDTH_P-1:0] wr_ptr_next_l;
  logic [PTR_WIDTH_P-1:0] wr_ptr_gray_q;
  logic [PTR_WIDTH_P-1:0] wr_ptr_gray_next_l;
  logic [PTR_WIDTH_P-1:0] wr_ptr_gray_sync_l;

  logic [PTR_WIDTH_P-1:0] rd_ptr_q;
  logic [PTR_WIDTH_P-1:0] rd_ptr_next_l;
  logic [PTR_WIDTH_P-1:0] rd_ptr_gray_q;
  logic [PTR_WIDTH_P-1:0] rd_ptr_gray_next_l;
  logic [PTR_WIDTH_P-1:0] rd_ptr_gray_sync_l;

  // handshakes, gray conversion, and empty/full flags
  assign wr_en_l = s_axis_tvalid_i && s_axis_tready_o;
  assign rd_en_l = m_axis_tvalid_o && m_axis_tready_i;
  assign wr_ptr_gray_next_l = wr_ptr_next_l ^ (wr_ptr_next_l >> 1);
  assign rd_ptr_gray_next_l = rd_ptr_next_l ^ (rd_ptr_next_l >> 1);
  assign m_axis_tvalid_o = (wr_ptr_gray_sync_l != rd_ptr_gray_q);

  generate
    if (ADDR_WIDTH_P == 1) begin : gen_full_d2
      assign s_axis_tready_o = (wr_ptr_gray_q != ~rd_ptr_gray_sync_l);
    end else begin : gen_full
      assign s_axis_tready_o = (wr_ptr_gray_q != {~rd_ptr_gray_sync_l[ADDR_WIDTH_P:ADDR_WIDTH_P-1], rd_ptr_gray_sync_l[ADDR_WIDTH_P-2:0]});
    end
  endgenerate

  sync2 #(
    .WIDTH_P(PTR_WIDTH_P)
  ) wr_to_rd_sync_inst (
    .clk_i(m_clk_i),
    .rstn_i(m_rstn_i),
    .sync_i(wr_ptr_gray_q),
    .sync_o(wr_ptr_gray_sync_l)
  );

  sync2 #(
    .WIDTH_P(PTR_WIDTH_P)
  ) rd_to_wr_sync_inst (
    .clk_i(s_clk_i),
    .rstn_i(s_rstn_i),
    .sync_i(rd_ptr_gray_q),
    .sync_o(rd_ptr_gray_sync_l)
  );

  // next pointer logic
  always_comb begin
    if (wr_en_l) begin
      wr_ptr_next_l = wr_ptr_q + PTR_WIDTH_P'(1);
    end else begin
      wr_ptr_next_l = wr_ptr_q;
    end

    if (rd_en_l) begin
      rd_ptr_next_l = rd_ptr_q + PTR_WIDTH_P'(1);
    end else begin
      rd_ptr_next_l = rd_ptr_q;
    end
  end

  // write domain
  always_ff @(posedge s_clk_i) begin
    if (!s_rstn_i) begin
      wr_ptr_q <= '0;
      wr_ptr_gray_q <= '0;
    end else begin
      wr_ptr_q <= wr_ptr_next_l;
      wr_ptr_gray_q <= wr_ptr_gray_next_l;
      if (wr_en_l) begin
        mem_q[wr_ptr_q[ADDR_WIDTH_P-1:0]] <= s_axis_tdata_i;
      end
    end
  end

  // read domain
  always_ff @(posedge m_clk_i) begin
    if (!m_rstn_i) begin
      rd_ptr_q <= '0;
      rd_ptr_gray_q <= '0;
      m_axis_tdata_o <= '0;
    end else begin
      rd_ptr_q <= rd_ptr_next_l;
      rd_ptr_gray_q <= rd_ptr_gray_next_l;
      m_axis_tdata_o <= mem_q[rd_ptr_next_l[ADDR_WIDTH_P-1:0]];
    end
  end

endmodule
