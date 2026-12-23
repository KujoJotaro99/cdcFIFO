// scoreboard
class scoreboard #(parameter WIDTH_P = 8);
  mailbox #(transaction #(WIDTH_P)) s_mon2scb;
  mailbox #(transaction #(WIDTH_P)) m_mon2scb;

  logic [WIDTH_P-1:0] exp_q[$];
  int pass_count;
  int fail_count;
  int wr_count;
  int rd_count;

  function new(
    mailbox #(transaction #(WIDTH_P)) s_mon2scb,
    mailbox #(transaction #(WIDTH_P)) m_mon2scb
  );
    this.s_mon2scb = s_mon2scb;
    this.m_mon2scb = m_mon2scb;
    pass_count = 0;
    fail_count = 0;
    wr_count = 0;
    rd_count = 0;
  endfunction

  task run();
    fork
      run_s();
      run_m();
    join_none
  endtask

  task run_s();
    transaction #(WIDTH_P) tr;

    forever begin
      s_mon2scb.get(tr);
      exp_q.push_back(tr.data);
      wr_count++;
    end
  endtask

  task run_m();
    transaction #(WIDTH_P) tr;
    logic [WIDTH_P-1:0] exp_data;

    forever begin
      m_mon2scb.get(tr);
      rd_count++;
      if (exp_q.size() == 0) begin
        $error("[SCB] Underflow @ %0t: received 0x%0h when queue empty", $time, tr.data);
        fail_count++;
      end else begin
        exp_data = exp_q.pop_front();
        if (tr.data !== exp_data) begin
          $error("[SCB] Mismatch @ %0t: exp=0x%0h got=0x%0h", $time, exp_data, tr.data);
          fail_count++;
        end else begin
          pass_count++;
        end
      end
    end
  endtask

  function void report();
    $display("[SCB] Writes: %0d, Reads: %0d, Pass: %0d, Fail: %0d, Remaining: %0d", wr_count, rd_count, pass_count, fail_count, exp_q.size());
    if ((fail_count == 0) && (exp_q.size() == 0) && (wr_count == rd_count)) begin
      $display("[SCB] TEST PASSED");
    end else begin
      $error("[SCB] TEST FAILED");
    end
  endfunction

endclass
