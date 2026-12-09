import { createPublicClient, http, parseAbiItem, type Address } from "viem";
import { Queue, Worker } from "bullmq";
import IORedis from "ioredis";

const required = (key: string): string => {
  const value = process.env[key];
  if (!value) throw new Error("Missing " + key);
  return value;
};
const vault = required("SOURCE_VAULT") as Address;
if (!/^0x[0-9a-fA-F]{40}$/.test(vault)) throw new Error("Invalid vault address");
const client = createPublicClient({ transport: http(required("SOURCE_RPC")) });
const redis = new IORedis(required("REDIS_URL"), { maxRetriesPerRequest: null });
const queue = new Queue("aegis-intents", { connection: redis });
const confirmations = BigInt(process.env.CONFIRMATIONS ?? "12");
const start = BigInt(required("START_BLOCK"));
if (confirmations < 1n || start < 0n) throw new Error("Invalid block configuration");
const event = parseAbiItem("event IntentCreated(bytes32 indexed id, (address user,address sourceToken,address destinationToken,address recipient,address settler,uint256 sourceChainId,uint256 destinationChainId,uint256 sourceAmount,uint256 destinationAmount,uint256 nonce,uint256 fillDeadline,uint256 refundDeadline) intent)");
const cursorKey = "aegis:cursor:" + vault.toLowerCase();
let stopping = false;
// Fail closed: never spend solver funds until a genuine proof pipeline and risk policy exist.
const worker = new Worker("aegis-intents", async job => {
  const receipt = await client.getTransactionReceipt({ hash: job.data.tx });
  if (receipt.status !== "success" || receipt.blockHash !== job.data.blockHash) throw new Error("Source transaction changed");
  console.info("Observed confirmed intent", job.data.id);
  return { state: "observed", reason: "Execution disabled pending verified settlement adapters" };
}, { connection: redis, concurrency: 4 });
worker.on("failed", (job, err) => console.error(job?.id, err.message));
for (const signal of ["SIGINT","SIGTERM"] as const) process.once(signal, () => { stopping = true; });
try {
  let cursor = BigInt(await redis.get(cursorKey) ?? start.toString());
  while (!stopping) {
    try {
      const head = await client.getBlockNumber();
      const safe = head - confirmations;
      if (safe >= cursor) {
        const end = cursor + 999n < safe ? cursor + 999n : safe;
        const logs = await client.getLogs({ address: vault, event, fromBlock: cursor, toBlock: end, strict: true });
        for (const log of logs) {
          await queue.add("observe", { id: log.args.id, tx: log.transactionHash, blockHash: log.blockHash }, { jobId: log.args.id, attempts: 5, backoff: { type: "exponential", delay: 1000 } });
        }
        await redis.set(cursorKey, (end + 1n).toString());
        cursor = end + 1n;
      }
    } catch (error) { console.error("Polling failed", error); }
    await new Promise(resolve => setTimeout(resolve, 3000));
  }
} finally {
  await worker.close(); await queue.close(); await redis.quit();
}
