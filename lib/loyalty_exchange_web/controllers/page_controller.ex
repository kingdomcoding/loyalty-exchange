defmodule LoyaltyExchangeWeb.PageController do
  use LoyaltyExchangeWeb, :controller

  alias LoyaltyExchange.Programs, as: ProgramsDomain
  alias LoyaltyExchange.Exchange, as: ExchangeDomain

  def index(conn, _params) do
    stats = fetch_stats()
    {:ok, programs} = ProgramsDomain.list_programs_sorted()
    {:ok, members} = ProgramsDomain.list_members_sorted()
    {:ok, rates} = ExchangeDomain.list_rates()
    base = base_url(conn)

    html(conn, render_page(stats, programs, members, rates, base))
  end

  def live_data(conn, _params) do
    stats = fetch_stats()
    {:ok, programs} = ProgramsDomain.list_programs_sorted()
    {:ok, members} = ProgramsDomain.list_members_sorted()
    {:ok, rates} = ExchangeDomain.list_rates()

    json(conn, %{
      stats: stats,
      programs: Enum.map(programs, fn p -> %{id: p.id, code: p.code, name: p.name, currency: p.currency} end),
      members: Enum.map(members, fn m -> %{id: m.id, name: m.name, email: m.email, external_id: m.external_id} end),
      rates: Enum.map(rates, fn r -> %{from_code: r.from_program.code, to_code: r.to_program.code, rate: r.rate} end)
    })
  end

  defp fetch_stats do
    {:ok, programs} = ProgramsDomain.list_programs()
    {:ok, members} = ProgramsDomain.list_members()
    {:ok, tx_stats} = ExchangeDomain.transaction_stats()

    %{
      programs: length(programs),
      members: length(members),
      transactions: tx_stats.total,
      completed: tx_stats.completed,
      failed: tx_stats.failed,
      total_exchanged: tx_stats.total_exchanged
    }
  end

  defp render_page(stats, programs, members, rates, base) do
    first_member = List.first(members)
    first_program = List.first(programs)
    second_program = Enum.at(programs, 1)

    """
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Loyalty Point Exchange API</title>
      <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #0f172a; color: #e2e8f0; line-height: 1.6; }
        .container { max-width: 1100px; margin: 0 auto; padding: 0 24px; }

        header { background: linear-gradient(135deg, #1e293b 0%, #0f172a 100%); border-bottom: 1px solid #334155; padding: 48px 0 40px; }
        header h1 { font-size: 2.2rem; font-weight: 700; color: #f8fafc; margin-bottom: 8px; }
        header h1 span { color: #818cf8; }
        header p { font-size: 1.1rem; color: #94a3b8; max-width: 700px; }
        .badge { display: inline-block; background: #1e1b4b; color: #a5b4fc; padding: 4px 12px; border-radius: 999px; font-size: 0.75rem; font-weight: 600; margin-right: 6px; margin-top: 16px; border: 1px solid #3730a3; }

        .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 16px; margin: 32px 0; }
        .stat { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 20px; text-align: center; }
        .stat .value { font-size: 2rem; font-weight: 700; color: #818cf8; }
        .stat .label { font-size: 0.8rem; color: #94a3b8; text-transform: uppercase; letter-spacing: 0.05em; margin-top: 4px; }

        section { margin: 40px 0; }
        h2 { font-size: 1.4rem; font-weight: 600; color: #f8fafc; margin-bottom: 16px; padding-bottom: 8px; border-bottom: 1px solid #334155; }
        h3 { font-size: 1.1rem; font-weight: 600; color: #cbd5e1; margin: 24px 0 8px; }

        table { width: 100%; border-collapse: collapse; background: #1e293b; border-radius: 12px; overflow: hidden; border: 1px solid #334155; }
        th { background: #334155; color: #f8fafc; font-size: 0.8rem; text-transform: uppercase; letter-spacing: 0.05em; padding: 12px 16px; text-align: left; }
        td { padding: 10px 16px; border-top: 1px solid #334155; font-size: 0.9rem; }
        .method { font-weight: 700; font-size: 0.8rem; padding: 3px 8px; border-radius: 4px; }
        .get { background: #064e3b; color: #6ee7b7; }
        .post { background: #1e1b4b; color: #a5b4fc; }
        td code { background: #0f172a; padding: 2px 6px; border-radius: 4px; font-size: 0.85rem; color: #e2e8f0; }

        .data-table td:first-child { font-weight: 600; color: #818cf8; }

        .code-block { background: #0f172a; border: 1px solid #334155; border-radius: 8px; padding: 16px; overflow-x: auto; margin: 8px 0 16px; position: relative; }
        .code-block pre { font-family: 'JetBrains Mono', 'Fira Code', monospace; font-size: 0.85rem; color: #e2e8f0; white-space: pre-wrap; word-break: break-all; }
        .code-block .comment { color: #64748b; }
        .copy-btn { position: absolute; top: 8px; right: 8px; background: #334155; color: #94a3b8; border: none; padding: 4px 10px; border-radius: 4px; cursor: pointer; font-size: 0.75rem; }
        .copy-btn:hover { background: #475569; color: #f8fafc; }

        .demo-panel { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 24px; margin: 16px 0; }
        .demo-btn { background: #4f46e5; color: white; border: none; padding: 12px 24px; border-radius: 8px; font-size: 0.95rem; font-weight: 600; cursor: pointer; transition: background 0.2s; }
        .demo-btn:hover { background: #4338ca; }
        .demo-btn:disabled { background: #334155; color: #64748b; cursor: not-allowed; }
        #demo-output { margin-top: 16px; font-family: 'JetBrains Mono', 'Fira Code', monospace; font-size: 0.82rem; }
        .demo-step { margin: 8px 0; padding: 10px 14px; border-radius: 6px; background: #0f172a; border-left: 3px solid #334155; }
        .demo-step.success { border-left-color: #22c55e; }
        .demo-step.error { border-left-color: #ef4444; }
        .demo-step.pending { border-left-color: #eab308; }
        .demo-step .step-title { font-weight: 600; color: #94a3b8; font-size: 0.75rem; text-transform: uppercase; margin-bottom: 4px; }
        .demo-step .step-body { color: #e2e8f0; white-space: pre-wrap; word-break: break-all; }

        .arch { background: #0f172a; border: 1px solid #334155; border-radius: 8px; padding: 20px; overflow-x: auto; }
        .arch pre { font-family: 'JetBrains Mono', 'Fira Code', monospace; font-size: 0.8rem; color: #94a3b8; }

        footer { border-top: 1px solid #334155; padding: 24px 0; margin-top: 48px; text-align: center; color: #64748b; font-size: 0.85rem; }
        footer a { color: #818cf8; text-decoration: none; }
        footer a:hover { text-decoration: underline; }

        .rate-arrow { color: #64748b; }
      </style>
    </head>
    <body>
      <header>
        <div class="container">
          <h1><span>&#9670;</span> Loyalty Point Exchange API</h1>
          <p>A proof-of-concept B2B loyalty marketplace API where brands tokenize loyalty points and users exchange them across programs. Built as a technical demonstration.</p>
          <span class="badge">Elixir</span>
          <span class="badge">Phoenix</span>
          <span class="badge">Ash Framework</span>
          <span class="badge">Broadway</span>
          <span class="badge">PostgreSQL</span>
        </div>
      </header>

      <div class="container">
        <div class="stats" id="stats-grid">
          <div class="stat"><div class="value" id="stat-programs">#{stats.programs}</div><div class="label">Programs</div></div>
          <div class="stat"><div class="value" id="stat-members">#{stats.members}</div><div class="label">Members</div></div>
          <div class="stat"><div class="value" id="stat-transactions">#{stats.transactions}</div><div class="label">Transactions</div></div>
          <div class="stat"><div class="value" id="stat-completed">#{stats.completed}</div><div class="label">Completed</div></div>
          <div class="stat"><div class="value" id="stat-failed">#{stats.failed}</div><div class="label">Failed</div></div>
          <div class="stat"><div class="value" id="stat-exchanged">#{format_number(stats.total_exchanged)}</div><div class="label">Points Exchanged</div></div>
        </div>

        <section>
          <h2>API Endpoints</h2>
          <table>
            <thead><tr><th>Method</th><th>Path</th><th>Description</th></tr></thead>
            <tbody>
              <tr><td><span class="method get">GET</span></td><td><code>/api/programs</code></td><td>List all active loyalty programs</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/programs/:id</code></td><td>Get a specific program</td></tr>
              <tr><td><span class="method post">POST</span></td><td><code>/api/programs</code></td><td>Create a new program</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/members</code></td><td>List all members</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/members/:id</code></td><td>Get a specific member</td></tr>
              <tr><td><span class="method post">POST</span></td><td><code>/api/members</code></td><td>Create a new member</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/members/:id/balances</code></td><td>List balances for a member</td></tr>
              <tr><td><span class="method post">POST</span></td><td><code>/api/members/:id/deposit</code></td><td>Deposit points into a balance</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/rates</code></td><td>List all exchange rates</td></tr>
              <tr><td><span class="method post">POST</span></td><td><code>/api/rates</code></td><td>Create/update an exchange rate</td></tr>
              <tr><td><span class="method post">POST</span></td><td><code>/api/exchanges</code></td><td>Request a point exchange</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/exchanges/:id</code></td><td>Get exchange transaction status</td></tr>
              <tr><td><span class="method get">GET</span></td><td><code>/api/health</code></td><td>Health check with DB status and uptime</td></tr>
            </tbody>
          </table>
        </section>

        <section>
          <h2>Live Data</h2>

          <h3>Programs</h3>
          <table class="data-table">
            <thead><tr><th>Code</th><th>Name</th><th>Currency</th><th>ID</th></tr></thead>
            <tbody id="programs-tbody">
              #{Enum.map_join(programs, "\n", fn p -> "<tr><td>#{p.code}</td><td>#{p.name}</td><td>#{p.currency}</td><td><code>#{p.id}</code></td></tr>" end)}
            </tbody>
          </table>

          <h3>Members</h3>
          <table class="data-table">
            <thead><tr><th>Name</th><th>Email</th><th>External ID</th><th>ID</th></tr></thead>
            <tbody id="members-tbody">
              #{Enum.map_join(members, "\n", fn m -> "<tr><td>#{m.name}</td><td>#{m.email}</td><td>#{m.external_id}</td><td><code>#{m.id}</code></td></tr>" end)}
            </tbody>
          </table>

          <h3>Exchange Rates</h3>
          <table class="data-table">
            <thead><tr><th>From</th><th></th><th>To</th><th>Rate</th></tr></thead>
            <tbody id="rates-tbody">
              #{Enum.map_join(rates, "\n", fn r -> "<tr><td>#{r.from_program.code}</td><td class='rate-arrow'>&#8594;</td><td>#{r.to_program.code}</td><td>#{r.rate}</td></tr>" end)}
            </tbody>
          </table>
        </section>

        <section>
          <h2>Interactive Demo</h2>
          <div class="demo-panel">
            <p style="color: #94a3b8; margin-bottom: 16px;">Run a complete exchange lifecycle: deposit points, exchange between programs via Broadway pipeline, and verify updated balances.</p>
            <button class="demo-btn" id="run-demo" onclick="runDemo()">Run Exchange Demo</button>
            <div id="demo-output"></div>
          </div>
        </section>

        <section>
          <h2>Example: curl Commands</h2>

          #{render_curl_examples(first_member, first_program, second_program, base)}
        </section>

        <section>
          <h2>Architecture</h2>
          <div class="arch">
    <pre>
    ┌─────────────────────────────────────────────────────────────┐
    │                    AshJsonApi Router                        │
    │  POST /api/exchanges  GET /api/programs  GET /api/members   │
    └──────────────┬──────────────────────────────────┬───────────┘
                   │                                  │
           ┌───────▼────────┐                ┌────────▼─────────┐
           │ Exchange Domain │                │ Programs Domain   │
           │ (Ash.Domain)    │                │ (Ash.Domain)      │
           │                 │                │                   │
           │ - Transaction   │                │ - Program         │
           │ - ExchangeRate  │                │ - Member          │
           │                 │                │ - Balance         │
           └───────┬─────────┘                └──────────────────┘
                   │                                    │
           ┌───────▼─────────┐       ┌──────────────────┘
           │ Broadway Pipeline│       │
           │                  │       │  ┌──────────────────────┐
           │ - pull from queue│       │  │ RateServer (GenServer)│
           │ - apply rate     │◄──────┘  │                       │
           │ - debit/credit   │◄─────────│ - ETS-backed cache    │
           │ - ack/fail       │          │ - periodic refresh    │
           └───────┬──────────┘          └──────────────────────┘
                   │
           ┌───────▼──────────┐
           │  PostgreSQL 16    │
           └──────────────────┘

    Application Supervision Tree:
    └── Supervisor (one_for_one)
        ├── Repo
        ├── PubSub
        ├── ExchangeQueue (GenServer + :queue)
        ├── RateServer (GenServer + ETS)
        ├── ExchangePipeline (Broadway)
        └── Endpoint</pre>
          </div>
        </section>

        <section>
          <h2>Key Design Decisions</h2>
          <table>
            <thead><tr><th>Decision</th><th>Rationale</th></tr></thead>
            <tbody>
              <tr><td><strong>Ash Framework</strong></td><td>Declarative resource modeling eliminates boilerplate controllers, JSON views, and context modules while auto-generating JSON:API endpoints</td></tr>
              <tr><td><strong>Ash Transactions</strong></td><td>Atomic debit/credit/status transitions via <code>transaction? true</code> &mdash; if any step fails the entire exchange rolls back</td></tr>
              <tr><td><strong>ETS Rate Cache</strong></td><td>O(1) concurrent reads for exchange rates without hitting PostgreSQL on every exchange</td></tr>
              <tr><td><strong>Broadway Pipeline</strong></td><td>Async exchange processing with configurable concurrency (4 processors, batching). Swap in SQS/RabbitMQ for production</td></tr>
              <tr><td><strong>Idempotency Keys</strong></td><td>Unique key per exchange prevents double-spend; duplicate requests return existing transaction</td></tr>
              <tr><td><strong>CHECK Constraint</strong></td><td>PostgreSQL <code>points >= 0</code> constraint on balances as database-level safety net</td></tr>
            </tbody>
          </table>
        </section>
      </div>

      <footer>
        <div class="container">
          Built with Elixir, Phoenix, and Ash Framework &middot;
          <a href="/api/health">Health Check</a> &middot;
          <a href="/api/open_api">OpenAPI Spec</a>
        </div>
      </footer>

      <script>
        async function runDemo() {
          const btn = document.getElementById('run-demo');
          const output = document.getElementById('demo-output');
          btn.disabled = true;
          btn.textContent = 'Running...';
          output.innerHTML = '';

          const baseUrl = window.location.origin;
          const ts = Date.now();

          try {
            // Step 1: Create a demo member
            addStep(output, 'Step 1: Create demo member', 'pending', 'Sending...');
            const memberRes = await fetch(baseUrl + '/api/members', {
              method: 'POST',
              headers: {'Content-Type': 'application/vnd.api+json'},
              body: JSON.stringify({data:{type:'member',attributes:{external_id:'DEMO-'+ts, email:'demo-'+ts+'@test.com', name:'Demo User '+ts}}})
            });
            const memberData = await memberRes.json();
            const memberId = memberData.data?.id;
            updateLastStep(output, 'success', JSON.stringify(memberData, null, 2));

            // Step 2: Get programs
            addStep(output, 'Step 2: Fetch programs', 'pending', 'Fetching...');
            const progRes = await fetch(baseUrl + '/api/programs');
            const progData = await progRes.json();
            const progs = progData.data || [];
            if (progs.length < 2) { updateLastStep(output, 'error', 'Need at least 2 programs. Run seeds first.'); btn.disabled = false; btn.textContent = 'Run Exchange Demo'; return; }
            const fromProg = progs[0];
            const toProg = progs[1];
            updateLastStep(output, 'success', 'Found ' + progs.length + ' programs. Using ' + fromProg.attributes.code + ' -> ' + toProg.attributes.code);

            // Step 3: Deposit points
            addStep(output, 'Step 3: Deposit 1000 ' + fromProg.attributes.code + ' points', 'pending', 'Depositing...');
            const depRes = await fetch(baseUrl + '/api/members/' + memberId + '/deposit', {
              method: 'POST',
              headers: {'Content-Type': 'application/json'},
              body: JSON.stringify({program_id: fromProg.id, amount: 1000})
            });
            const depData = await depRes.json();
            updateLastStep(output, 'success', JSON.stringify(depData, null, 2));

            // Step 4: Request exchange
            const idempKey = 'demo-' + ts;
            addStep(output, 'Step 4: Exchange 100 ' + fromProg.attributes.code + ' -> ' + toProg.attributes.code, 'pending', 'Requesting...');
            const exRes = await fetch(baseUrl + '/api/exchanges', {
              method: 'POST',
              headers: {'Content-Type': 'application/json'},
              body: JSON.stringify({member_id: memberId, from_program_id: fromProg.id, to_program_id: toProg.id, from_amount: 100, idempotency_key: idempKey})
            });
            const exData = await exRes.json();
            const txId = exData.data?.id;
            updateLastStep(output, 'success', JSON.stringify(exData, null, 2));

            // Step 5: Poll for completion
            addStep(output, 'Step 5: Poll for completion (Broadway async processing)', 'pending', 'Polling...');
            let txStatus = exData.data?.status;
            let pollData = exData;
            for (let i = 0; i < 10 && txStatus !== 'completed' && txStatus !== 'failed'; i++) {
              await sleep(500);
              const pollRes = await fetch(baseUrl + '/api/exchanges/' + txId);
              pollData = await pollRes.json();
              txStatus = pollData.data?.status;
            }
            updateLastStep(output, txStatus === 'completed' ? 'success' : 'error', JSON.stringify(pollData, null, 2));

            // Step 6: Verify balances
            addStep(output, 'Step 6: Verify updated balances', 'pending', 'Checking...');
            const balRes = await fetch(baseUrl + '/api/members/' + memberId + '/balances');
            const balData = await balRes.json();
            updateLastStep(output, 'success', JSON.stringify(balData, null, 2));

            // Step 7: Idempotency check
            addStep(output, 'Step 7: Idempotency check (same key returns same transaction)', 'pending', 'Sending duplicate...');
            const dupRes = await fetch(baseUrl + '/api/exchanges', {
              method: 'POST',
              headers: {'Content-Type': 'application/json'},
              body: JSON.stringify({member_id: memberId, from_program_id: fromProg.id, to_program_id: toProg.id, from_amount: 100, idempotency_key: idempKey})
            });
            const dupData = await dupRes.json();
            const same = dupData.data?.id === txId;
            updateLastStep(output, same ? 'success' : 'error', (same ? 'Same transaction returned (idempotent!)' : 'Different transaction (not idempotent!)') + '\\n' + JSON.stringify(dupData, null, 2));

          } catch (e) {
            addStep(output, 'Error', 'error', e.message);
          }

          btn.disabled = false;
          btn.textContent = 'Run Exchange Demo';
        }

        function addStep(container, title, status, body) {
          const div = document.createElement('div');
          div.className = 'demo-step ' + status;
          div.innerHTML = '<div class="step-title">' + title + '</div><div class="step-body">' + escapeHtml(body) + '</div>';
          container.appendChild(div);
        }

        function updateLastStep(container, status, body) {
          const steps = container.querySelectorAll('.demo-step');
          const last = steps[steps.length - 1];
          if (last) {
            last.className = 'demo-step ' + status;
            last.querySelector('.step-body').textContent = body;
          }
        }

        function escapeHtml(text) {
          const div = document.createElement('div');
          div.textContent = text;
          return div.innerHTML;
        }

        function sleep(ms) { return new Promise(r => setTimeout(r, ms)); }

        // Live data polling
        function formatNumber(n) {
          if (n >= 1000000) return Math.floor(n / 1000000) + 'M';
          if (n >= 1000) return Math.floor(n / 1000) + 'K';
          return String(n);
        }

        function refreshData() {
          fetch(window.location.origin + '/api/live_data')
            .then(r => r.json())
            .then(data => {
              // Update stats
              document.getElementById('stat-programs').textContent = data.stats.programs;
              document.getElementById('stat-members').textContent = data.stats.members;
              document.getElementById('stat-transactions').textContent = data.stats.transactions;
              document.getElementById('stat-completed').textContent = data.stats.completed;
              document.getElementById('stat-failed').textContent = data.stats.failed;
              document.getElementById('stat-exchanged').textContent = formatNumber(data.stats.total_exchanged);

              // Update programs table
              document.getElementById('programs-tbody').innerHTML = data.programs.map(p =>
                '<tr><td>' + p.code + '</td><td>' + p.name + '</td><td>' + p.currency + '</td><td><code>' + p.id + '</code></td></tr>'
              ).join('');

              // Update members table
              document.getElementById('members-tbody').innerHTML = data.members.map(m =>
                '<tr><td>' + m.name + '</td><td>' + m.email + '</td><td>' + m.external_id + '</td><td><code>' + m.id + '</code></td></tr>'
              ).join('');

              // Update rates table
              document.getElementById('rates-tbody').innerHTML = data.rates.map(r =>
                '<tr><td>' + r.from_code + '</td><td class="rate-arrow">&#8594;</td><td>' + r.to_code + '</td><td>' + r.rate + '</td></tr>'
              ).join('');
            })
            .catch(() => {}); // Silently ignore polling errors
        }

        setInterval(refreshData, 5000);
      </script>
    </body>
    </html>
    """
  end

  defp render_curl_examples(member, from_prog, to_prog, base) do
    member_id = if member, do: member.id, else: "{member_id}"
    from_id = if from_prog, do: from_prog.id, else: "{from_program_id}"
    to_id = if to_prog, do: to_prog.id, else: "{to_program_id}"
    from_code = if from_prog, do: from_prog.code, else: "SKY"
    to_code = if to_prog, do: to_prog.code, else: "SHOP"

    """
    <h3>List Programs</h3>
    <div class="code-block"><button class="copy-btn" onclick="copyCode(this)">Copy</button><pre>curl #{base}/api/programs</pre></div>

    <h3>Deposit Points</h3>
    <div class="code-block"><button class="copy-btn" onclick="copyCode(this)">Copy</button><pre>curl -X POST #{base}/api/members/#{member_id}/deposit \\
      -H "Content-Type: application/json" \\
      -d '{"program_id":"#{from_id}","amount":5000}'</pre></div>

    <h3>Request Exchange (100 #{from_code} &#8594; #{to_code})</h3>
    <div class="code-block"><button class="copy-btn" onclick="copyCode(this)">Copy</button><pre>curl -X POST #{base}/api/exchanges \\
      -H "Content-Type: application/json" \\
      -d '{
        "member_id": "#{member_id}",
        "from_program_id": "#{from_id}",
        "to_program_id": "#{to_id}",
        "from_amount": 100,
        "idempotency_key": "unique-key-123"
      }'</pre></div>

    <h3>Check Balances</h3>
    <div class="code-block"><button class="copy-btn" onclick="copyCode(this)">Copy</button><pre>curl #{base}/api/members/#{member_id}/balances</pre></div>

    <script>
    function copyCode(btn) {
      const pre = btn.parentElement.querySelector('pre');
      navigator.clipboard.writeText(pre.textContent);
      btn.textContent = 'Copied!';
      setTimeout(() => btn.textContent = 'Copy', 1500);
    }
    </script>
    """
  end

  defp base_url(conn) do
    scheme = if conn.scheme == :https or Plug.Conn.get_req_header(conn, "x-forwarded-proto") == ["https"], do: "https", else: "http"
    host = conn.host
    port = conn.port

    case {scheme, port} do
      {"https", 443} -> "#{scheme}://#{host}"
      {"http", 80} -> "#{scheme}://#{host}"
      _ -> "#{scheme}://#{host}:#{port}"
    end
  end

  defp format_number(n) when is_integer(n) and n >= 1_000_000, do: "#{div(n, 1_000_000)}M"
  defp format_number(n) when is_integer(n) and n >= 1_000, do: "#{div(n, 1_000)}K"
  defp format_number(n), do: "#{n}"
end
