const IntegrityCheckerService = require('../src/services/integrityChecker');
const db = require('../src/config/database');

async function main() {
  await db.initSchema();
  IntegrityCheckerService.generateBaselineManifest();
  await db.run("UPDATE security_state SET current_state = 'NORMAL', updated_by = 'ADMIN', lock_reason = 'Baseline updated after legitimate changes' WHERE id = 1");
  console.log('✓ Baseline manifest updated and security state reset to NORMAL');
  process.exit(0);
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
