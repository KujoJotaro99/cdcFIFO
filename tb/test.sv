// test
class test #(
  parameter WIDTH_P = 8,
  parameter DEPTH_P = 8
);
  environment #(WIDTH_P) env;
  int total_tr;

  function new(
    virtual interface axis_if #(WIDTH_P) s_vif,
    virtual interface axis_if #(WIDTH_P) m_vif
  );
    env = new(s_vif, m_vif);
    total_tr = 0;
  endfunction

  task start_env();
    env.scb.run();
    fork
      env.s_agent.mon.run();
      env.s_agent.drv.run();
      env.m_agent.mon.run();
      env.m_agent.drv.run();
    join_none
  endtask

  task send_s(logic [WIDTH_P-1:0] data, int delay = 0);
    transaction #(WIDTH_P) tr;
    tr = new();
    tr.data = data;
    tr.delay = delay;
    env.s_agent.gen2drv.put(tr);
    @(env.s_agent.drv_done);
  endtask

  task send_m(int delay = 0);
    transaction #(WIDTH_P) tr;
    tr = new();
    tr.delay = delay;
    env.m_agent.gen2drv.put(tr);
    @(env.m_agent.drv_done);
  endtask

  // directed: fill to DEPTH_P then drain
  task test_fill_drain();
    for (int i = 0; i < DEPTH_P; i++) begin
      send_s(i[WIDTH_P-1:0], 0);
    end
    for (int i = 0; i < DEPTH_P; i++) begin
      send_m(0);
    end
    total_tr += DEPTH_P;
  endtask

  // directed: zero delay simultaneous read and write
  task test_back_to_back(int n = 32);
    fork
      for (int i = 0; i < n; i++) begin
        send_s($urandom(), 0);
      end
      for (int i = 0; i < n; i++) begin
        send_m(0);
      end
    join
    total_tr += n;
  endtask

  // directed: slow consumer to force backpressure
  task test_slow_consumer(int n = 32);
    fork
      for (int i = 0; i < n; i++) begin
        send_s($urandom(), 0);
      end
      for (int i = 0; i < n; i++) begin
        send_m(4);
      end
    join
    total_tr += n;
  endtask

  // random
  task test_random(int n = 100);
    env.s_agent.gen.num_tr = n;
    env.m_agent.gen.num_tr = n;
    fork
      env.s_agent.gen.run();
      env.m_agent.gen.run();
    join
    total_tr += n;
  endtask

  task run();
    start_env();

    test_fill_drain();
    test_back_to_back(32);
    test_slow_consumer(32);
    test_random(100);

    wait (env.scb.rd_count == total_tr);
    env.scb.report();
  endtask

endclass
