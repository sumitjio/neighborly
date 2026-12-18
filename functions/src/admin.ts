import { randomUUID } from "node:crypto";
import { getAuth, type UserRecord } from "firebase-admin/auth";
import { FieldPath, FieldValue, getFirestore, Timestamp, type Firestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { HttpsError, onCall, type CallableRequest } from "firebase-functions/v2/https";

const pageSize = 25;
const adminOptions = { enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== "true" };

async function requireAdmin(request: CallableRequest): Promise<string> {
  if (!request.auth || request.auth.token.email_verified !== true || request.auth.token.admin !== true) {
    throw new HttpsError("permission-denied", "A verified administrator account is required.");
  }
  const user = await getAuth().getUser(request.auth.uid);
  if (user.disabled || user.customClaims?.admin !== true) {
    throw new HttpsError("permission-denied", "Administrator access has been revoked.");
  }
  return user.uid;
}

function shortString(value: unknown, label: string, max: number, min = 1): string {
  if (typeof value !== "string" || value.trim().length < min || value.trim().length > max) {
    throw new HttpsError("invalid-argument", `Enter a valid ${label}.`);
  }
  return value.trim();
}

function documentId(value: unknown): string {
  const id = shortString(value, "record ID", 370);
  if (!/^[A-Za-z0-9_-]+$/.test(id)) throw new HttpsError("invalid-argument", "Invalid record ID.");
  return id;
}

function accountRow(user: UserRecord) {
  return { id: user.uid, email: user.email ?? "", displayName: user.displayName ?? "",
    disabled: user.disabled, admin: user.customClaims?.admin === true,
    createdAt: user.metadata.creationTime ?? "" };
}

function audit(actor: string, action: string, subject: string, note = "") {
  return { actor, action, subject, note, createdAt: FieldValue.serverTimestamp() };
}

async function countAccounts(): Promise<number> {
  let result = await getAuth().listUsers(1000);
  let count = result.users.length;
  while (result.pageToken) {
    result = await getAuth().listUsers(1000, result.pageToken);
    count += result.users.length;
  }
  return count;
}

export const adminOverview = onCall(adminOptions, async (request) => {
  await requireAdmin(request);
  const db = getFirestore();
  const [users, communities, posts, requests, reports] = await Promise.all([
    countAccounts(),
    db.collection("communities").count().get(),
    db.collection("posts").count().get(),
    db.collection("community_membership_requests").where("status", "==", "pending").count().get(),
    db.collection("reports").where("status", "==", "pending").count().get(),
  ]);
  return { users, communities: communities.data().count, posts: posts.data().count,
    requests: requests.data().count, reports: reports.data().count };
});

export const adminListUsers = onCall(adminOptions, async (request) => {
  await requireAdmin(request);
  const raw = request.data ?? {};
  if (raw.search) {
    const search = shortString(raw.search, "email or UID", 300);
    try {
      const account = search.includes("@")
        ? await getAuth().getUserByEmail(search)
        : await getAuth().getUser(documentId(search));
      return { rows: [accountRow(account)], next: null };
    } catch (error: unknown) {
      if (typeof error === "object" && error !== null && "code" in error && error.code === "auth/user-not-found") {
        return { rows: [], next: null };
      }
      throw error;
    }
  }
  const token = raw.after ? shortString(raw.after, "page cursor", 3000) : undefined;
  const result = await getAuth().listUsers(pageSize, token);
  return { rows: result.users.map(accountRow), next: result.pageToken ?? null };
});

const collections = {
  communities: "communities",
  posts: "posts",
  reports: "reports",
  audit: "audit_logs",
} as const;

type Table = keyof typeof collections;

function recordRow(table: Table, id: string, data: FirebaseFirestore.DocumentData) {
  const createdAt = data.createdAt instanceof Timestamp ? data.createdAt.toDate().toISOString() : "";
  switch (table) {
    case "communities":
      return { id, name: data.name, area: data.area, description: data.description, access: data.access, createdAt };
    case "posts":
      return { id, author: data.author, communityId: data.communityId, category: data.category, text: data.text, createdAt };
    case "reports":
      return { id, targetType: data.targetType, targetId: data.targetId, reporterId: data.reporterId,
        reason: data.reason, status: data.status, createdAt };
    case "audit":
      return { id, actor: data.actor, action: data.action, subject: data.subject, note: data.note, createdAt };
  }
}

export const adminListRecords = onCall(adminOptions, async (request) => {
  await requireAdmin(request);
  const data = request.data ?? {};
  if (typeof data.table !== "string" || !Object.hasOwn(collections, data.table)) {
    throw new HttpsError("invalid-argument", "Choose a supported admin table.");
  }
  const table = data.table as Table;
  const collection = getFirestore().collection(collections[table]);
  let query: FirebaseFirestore.Query = collection;
  const search = data.search ? shortString(data.search, "search", 185) : "";
  if (table === "reports" && data.status) {
    if (!["pending", "resolved", "dismissed"].includes(data.status)) {
      throw new HttpsError("invalid-argument", "Unknown report status.");
    }
    query = query.where("status", "==", data.status);
  }

  if (table === "audit") {
    query = query.orderBy("createdAt", "desc").orderBy(FieldPath.documentId(), "desc");
    if (data.after) {
      const cursor = shortString(data.after, "page cursor", 420).split(":");
      const seconds = Number(cursor[0]);
      const nanos = Number(cursor[1]);
      if (cursor.length !== 3 || !Number.isSafeInteger(seconds) || seconds <= 0 ||
          !Number.isInteger(nanos) || nanos < 0 || nanos >= 1e9) {
        throw new HttpsError("invalid-argument", "An audit cursor was invalid.");
      }
      query = query.startAfter(new Timestamp(seconds, nanos), documentId(cursor[2]));
    }
  } else if (table === "communities" && search) {
    query = query.orderBy("name").orderBy(FieldPath.documentId()).endAt(search + "\uf8ff");
    if (data.after) {
      const cursor = shortString(data.after, "page cursor", 400).split("\n");
      if (cursor.length !== 2 || !cursor[0].startsWith(search)) {
        throw new HttpsError("invalid-argument", "A community cursor was invalid.");
      }
      query = query.startAfter(cursor[0], documentId(cursor[1]));
    } else {
      query = query.startAt(search);
    }
  } else {
    query = query.orderBy(FieldPath.documentId());
    if (search) {
      const prefix = documentId(search);
      query = query.endAt(prefix + "\uf8ff");
      if (!data.after) query = query.startAt(prefix);
    }
    if (data.after) query = query.startAfter(documentId(data.after));
  }
  const response = await query.limit(pageSize + 1).get();
  const visible = response.docs.slice(0, pageSize);
  const last = visible.at(-1);
  const auditTime = table === "audit" ? last?.get("createdAt") as Timestamp | undefined : undefined;
  const next = response.size <= pageSize || !last ? null
    : auditTime ? `${auditTime.seconds}:${auditTime.nanoseconds}:${last.id}`
    : table === "communities" && search ? `${last.get("name")}\n${last.id}` : last.id;
  return { rows: visible.map((record) => recordRow(table, record.id, record.data())), next };
});

async function withAccountLease<T>(db: Firestore, target: string, task: () => Promise<T>): Promise<T> {
  const ref = db.collection("account_operations").doc(target);
  const owner = randomUUID();
  await db.runTransaction(async (tx) => {
    const state = await tx.get(ref);
    const expiry = state.get("expiresAt") as Timestamp | undefined;
    if (expiry && expiry.toMillis() > Date.now()) {
      throw new HttpsError("aborted", "Another administrator is updating this account. Try again shortly.");
    }
    tx.set(ref, { owner, expiresAt: Timestamp.fromMillis(Date.now() + 120_000) });
  });
  try {
    return await task();
  } finally {
    await db.runTransaction(async (tx) => {
      if ((await tx.get(ref)).get("owner") === owner) tx.delete(ref);
    }).catch(() => {});
  }
}

export const adminChangeAccount = onCall({ ...adminOptions, timeoutSeconds: 60 }, async (request) => {
  const actor = await requireAdmin(request);
  const target = documentId(request.data?.id);
  const disabled = request.data?.disabled;
  if (typeof disabled !== "boolean" || target === actor) {
    throw new HttpsError("invalid-argument", "Choose another account and a valid action.");
  }
  const auth = getAuth();
  const db = getFirestore();
  const restricted = db.collection("account_restrictions").doc(target);
  return withAccountLease(db, target, async () => {
    const record = await auth.getUser(target);
    if (record.customClaims?.admin === true) {
      throw new HttpsError("failed-precondition", "Revoke administrator access before suspending this account.");
    }
    if (disabled) {
      await db.runTransaction(async (tx) => {
        if ((await tx.get(restricted)).exists) return;
        tx.create(restricted, { restrictedAt: FieldValue.serverTimestamp(), actor });
        tx.create(db.collection("audit_logs").doc(), audit(actor, "account.suspend", target));
      });
      await auth.updateUser(target, { disabled: true });
      await auth.revokeRefreshTokens(target);
    } else {
      await auth.updateUser(target, { disabled: false });
      await db.runTransaction(async (tx) => {
        const current = await tx.get(restricted);
        if (!current.exists && !record.disabled) return;
        tx.delete(restricted);
        tx.create(db.collection("audit_logs").doc(), audit(actor, "account.reinstate", target));
      });
    }
    return { ok: true };
  });
});

export const adminUpdateCommunity = onCall(adminOptions, async (request) => {
  const actor = await requireAdmin(request);
  const target = documentId(request.data?.id);
  const name = shortString(request.data?.name, "community name", 80, 3);
  const description = shortString(request.data?.description ?? "", "description", 400, 0);
  const db = getFirestore();
  const batch = db.batch();
  batch.update(db.collection("communities").doc(target), { name, description });
  batch.create(db.collection("audit_logs").doc(), audit(actor, "community.update", target));
  await batch.commit();
  return { ok: true };
});

export const adminRemovePost = onCall(adminOptions, async (request) => {
  const actor = await requireAdmin(request);
  const target = documentId(request.data?.id);
  const note = shortString(request.data?.note, "moderation reason", 300, 3);
  const db = getFirestore();
  await db.runTransaction(async (tx) => {
    const doc = db.collection("posts").doc(target);
    if (!(await tx.get(doc)).exists) return;
    tx.delete(doc);
    tx.create(db.collection("audit_logs").doc(), audit(actor, "post.remove", target, note));
  });
  return { ok: true };
});

export const adminPostDetails = onCall(adminOptions, async (request) => {
  await requireAdmin(request);
  const id = documentId(request.data?.id);
  const post = await getFirestore().collection("posts").doc(id).get();
  const data = post.data();
  if (!data) return { found: false };
  let photo: string | null = null;
  if (typeof data.imagePath === "string" &&
      data.imagePath.startsWith(`post-images/${data.communityId}/${id}/`)) {
    const file = getStorage().bucket().file(data.imagePath);
    try {
      const [metadata] = await file.getMetadata();
      if (Number(metadata.size) <= 2 * 1024 * 1024 && metadata.contentType === "image/jpeg") {
        const [bytes] = await file.download();
        photo = bytes.toString("base64");
      }
    } catch (error: unknown) {
      if (typeof error !== "object" || error === null || !("code" in error) || error.code !== 404) throw error;
    }
  }
  return { found: true, text: data.text, photo };
});

export const adminReviewReport = onCall(adminOptions, async (request) => {
  const actor = await requireAdmin(request);
  const target = documentId(request.data?.id);
  const decision = request.data?.decision;
  const note = shortString(request.data?.note, "review note", 300, 3);
  if (!["resolve", "dismiss", "removePost"].includes(decision)) {
    throw new HttpsError("invalid-argument", "Unknown review decision.");
  }
  const db = getFirestore();
  const report = db.collection("reports").doc(target);
  await db.runTransaction(async (tx) => {
    const record = (await tx.get(report)).data();
    if (!record) throw new HttpsError("not-found", "The report is unavailable.");
    if (record.status !== "pending") throw new HttpsError("failed-precondition", "This report was already reviewed.");
    if (decision === "removePost") {
      if (record.targetType !== "post") throw new HttpsError("failed-precondition", "This report does not target a post.");
      tx.delete(db.collection("posts").doc(documentId(record.targetId)));
    }
    const status = decision === "dismiss" ? "dismissed" : "resolved";
    tx.update(report, { status, reviewedAt: FieldValue.serverTimestamp(), reviewedBy: actor, resolution: note });
    tx.set(db.collection("moderation_queue").doc(target), { reportId: target, status }, { merge: true });
    tx.create(db.collection("audit_logs").doc(), audit(actor, `report.${decision}`, target, note));
  });
  return { ok: true };
});
