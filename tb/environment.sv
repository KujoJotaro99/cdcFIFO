// environment
class environment #(parameter WIDTH_P = 8);
  virtual interface axis_if #(WIDTH_P) s_vif;
  virtual interface axis_if #(WIDTH_P) m_vif;

  mailbox #(transaction #(WIDTH_P)) s_mon2scb;
  mailbox #(transaction #(WIDTH_P)) m_mon2scb;

  agent #(WIDTH_P) s_agent;
  agent #(WIDTH_P) m_agent;
  scoreboard #(WIDTH_P) scb;

  int num_tr;

  function new(
    virtual interface axis_if #(WIDTH_P) s_vif,
    virtual interface axis_if #(WIDTH_P) m_vif,
    int num_tr = 100
  );
    this.s_vif = s_vif;
    this.m_vif = m_vif;
    this.num_tr = num_tr;

    s_mon2scb = new();
    m_mon2scb = new();

    s_agent = new(s_vif, s_mon2scb, 1'b0, num_tr);
    m_agent = new(m_vif, m_mon2scb, 1'b1, num_tr);
    scb = new(s_mon2scb, m_mon2scb);
  endfunction

  task run();
    scb.run();

    fork
      s_agent.run();
      m_agent.run();
    join

    wait (scb.rd_count == num_tr);
    scb.report();
  endtask

endclass
