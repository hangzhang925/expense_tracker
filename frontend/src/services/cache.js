import { openDB } from "idb";

async function db() {
  return openDB("expense-tracker-cache", 1, {
    upgrade(database) {
      if (!database.objectStoreNames.contains("documents")) {
        database.createObjectStore("documents");
      }
    }
  });
}

export async function writeCache(key, value) {
  const database = await db();
  await database.put("documents", { value, updatedAt: Date.now() }, key);
}

export async function readCache(key) {
  const database = await db();
  return database.get("documents", key);
}
