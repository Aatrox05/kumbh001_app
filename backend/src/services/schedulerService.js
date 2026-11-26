const KumbhIngestionService = require('./kumbhIngestionService');
const Logger = require('../utils/logger');

class SchedulerService {
  constructor() {
    this.intervalId = null;
    this.isIngesting = false;
    
    // Default: 30 minutes polling interval (1,800,000 ms). Minimum bound: 60 seconds (60,000 ms)
    const envInterval = parseInt(process.env.INGESTION_INTERVAL_MS, 10);
    if (!isNaN(envInterval) && envInterval >= 60000) {
      this.intervalMs = envInterval;
    } else {
      this.intervalMs = 30 * 60 * 1000;
    }
  }

  /**
   * Start scheduled ingestion background worker
   */
  start() {
    if (this.intervalId) {
      Logger.warn('[Scheduler] Ingestion scheduler is already running.');
      return;
    }

    Logger.info(`[Scheduler] Starting ingestion scheduler with interval: ${this.intervalMs / 1000}s`);

    // Initial delayed run after 5 seconds
    setTimeout(() => {
      this.triggerImmediate('INITIAL_STARTUP');
    }, 5000);

    this.intervalId = setInterval(() => {
      this.triggerImmediate('SCHEDULED_INTERVAL');
    }, this.intervalMs);
  }

  /**
   * Trigger immediate ingestion with concurrency guard
   */
  async triggerImmediate(triggerReason = 'MANUAL') {
    if (this.isIngesting) {
      Logger.warn(`[Scheduler] Ingestion job already in progress. Skipping trigger '${triggerReason}'.`);
      return { status: 'SKIPPED', reason: 'IN_PROGRESS' };
    }

    this.isIngesting = true;
    Logger.info(`[Scheduler] Triggering ingestion run (${triggerReason})...`);

    try {
      const results = await KumbhIngestionService.ingestAllSources();
      Logger.info(`[Scheduler] Ingestion run completed successfully (${triggerReason}).`);
      return { status: 'COMPLETED', results };
    } catch (err) {
      Logger.error(`[Scheduler] Ingestion run failed (${triggerReason}): ${err.message}`);
      return { status: 'FAILED', error: err.message };
    } finally {
      this.isIngesting = false;
    }
  }

  /**
   * Stop scheduled worker
   */
  stop() {
    if (this.intervalId) {
      clearInterval(this.intervalId);
      this.intervalId = null;
      Logger.info('[Scheduler] Ingestion scheduler stopped.');
    }
  }
}

const schedulerInstance = new SchedulerService();
module.exports = schedulerInstance;
