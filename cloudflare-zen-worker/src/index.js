export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === '/query' && request.method === 'GET') {
      const txn = url.searchParams.get('txn');
      const amount = url.searchParams.get('amount');
      const currency = url.searchParams.get('currency') || 'USD';
      const authCurrency = url.searchParams.get('authCurrency') || 'EUR';

      if (!txn || !amount) {
        return new Response('Missing txn or amount', { status: 400 });
      }

      // Get job from R2 bucket (direct query to r2 bucket for loaded cowboy jobs)
      const jobKey = `cowboy-jobs/${txn}`;
      let job = null;
      try {
        const jobObj = await env.JOBS_BUCKET.get(jobKey);
        if (jobObj) {
          job = JSON.parse(jobObj);
        }
      } catch (e) {
        console.log('R2 get error:', e);
      }

      // Mock Zen authorization calculation (ported from PL/Python)
      const amt = parseFloat(amount);
      const fee = Math.round((amt * 0.015) * 100) / 100;
      const authAmount = Math.round((amt + fee) * 100) / 100;
      const result = {
        merchantTransactionId: txn,
        transactionType: 'TRT_PURCHASE',
        sourceCurrency: currency,
        authorizationCurrency: authCurrency,
        requestedAmount: amount,
        job,
        channels: [{
          paymentData: [
            { paymentMethod: 'PME_CARD', paymentChannel: 'PCL_CARD', cardOrganization: 'COR_VISA' }
          ],
          authorization: {
            amount: authAmount.toFixed(2),
            fee: fee.toFixed(2),
            currency: authCurrency
          }
        }],
        mock: true,
        status: 'pending'
      };

      // Store result in KV (notify bonus job inside KV)
      await env.ZEN_KV.put(txn, JSON.stringify(result));

      return Response.json(result);
    }

    return new Response('Zen Payment Worker: Use /query?txn=ABC&amount=100.00&currency=USD&authCurrency=EUR or configure cron for scheduled bonus jobs', { status: 200 });
  },

  async scheduled(event, env, ctx) {
    console.log('Scheduled bonus notify job run at:', event.scheduledTime);
    try {
      const { keys } = await env.ZEN_KV.list({ limit: 10 });
      for (const key of keys) {
        const resultStr = await env.ZEN_KV.get(key.name);
        if (!resultStr) continue;
        const result = JSON.parse(resultStr);
        if (result.status === 'pending') {
          // Simulate notify bonus processing for loaded cowboy jobs
          console.log(`Processing bonus for ${key.name}`);
          const updated = {
            ...result,
            status: 'processed',
            processedAt: event.scheduledTime,
            bonusNotified: true
          };
          await env.ZEN_KV.put(key.name, JSON.stringify(updated));
        }
      }
      console.log(`Processed ${keys.length} keys`);
    } catch (e) {
      console.error('Scheduled job error:', e);
    }
  }
};
