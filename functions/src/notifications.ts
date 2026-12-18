import { createHash } from "node:crypto";
import { getFirestore, FieldValue, type Query } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { logger } from "firebase-functions";

export type Alert = {
  recipientId: string;
  kind: string;
  title: string;
  body: string;
  route: string;
};

export function notificationId(eventId: string, recipientId: string): string {
  return createHash("sha256").update(eventId).update("\0").update(recipientId).digest("hex");
}

export async function deliver(eventId: string, alert: Alert): Promise<void> {
  const db = getFirestore();
  const id = notificationId(eventId, alert.recipientId);
  const ref = db.collection("notifications").doc(id);
  const firstDelivery = await db.runTransaction(async (tx) => {
    const [existing, suspended] = await tx.getAll(
      ref, db.collection("account_restrictions").doc(alert.recipientId),
    );
    if (existing.exists || suspended.exists) return false;
    tx.create(ref, { ...alert, createdAt: FieldValue.serverTimestamp(), readAt: null });
    return true;
  });
  if (!firstDelivery || process.env.FUNCTIONS_EMULATOR === "true") return;

  // Keep text from private messages, threads, and requests out of system previews.
  const target = await db.collection("users").doc(alert.recipientId).collection("devices")
    .orderBy("updatedAt", "desc").limit(100).get();
  if (target.empty) return;
  const registered = target.docs.filter((device) => typeof device.get("installationId") === "string");
  const byInstallation = new Map(
    registered.map((device) => [device.get("installationId") as string, device]),
  );
  if (byInstallation.size === 0) return;
  const installations = [...byInstallation.keys()];
  try {
    const result = await getMessaging().sendEachForMulticast({
      // Firebase Admin supports FIDs through the multicast tokens field during migration.
      tokens: installations,
      notification: { title: "Neighborly", body: "You have a new notification." },
      data: { notificationId: id },
      android: { notification: { tag: id } },
      apns: { headers: { "apns-collapse-id": id } },
    });
    await Promise.all(result.responses.map(async (response, index) => {
      const code = response.error?.code;
      if (code !== "messaging/registration-token-not-registered" &&
          code !== "messaging/invalid-registration-token") return;
      const snapshot = byInstallation.get(installations[index]);
      if (!snapshot) return;
      await snapshot.ref.delete({ lastUpdateTime: snapshot.updateTime }).catch(() => {});
    }));
  } catch (error) {
    logger.warn("Push delivery failed; the in-app notification is available.", {
      notificationId: id,
      errorCode: typeof error === "object" && error !== null && "code" in error ? error.code : "unknown",
    });
  }
}

export async function eachMember(query: Query, visit: (uid: string) => Promise<void>): Promise<void> {
  let page = await query.limit(80).get();
  while (!page.empty) {
    for (let index = 0; index < page.docs.length; index += 12) {
      await Promise.all(page.docs.slice(index, index + 12).map((member) => visit(member.id)));
    }
    if (page.size < 80) return;
    page = await query.startAfter(page.docs[page.docs.length - 1]).limit(80).get();
  }
}
