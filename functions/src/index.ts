import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";

import { deliver, eachMember } from "./notifications";

export * from "./admin";

initializeApp();

export const onCommunityRequest = onDocumentCreated("community_membership_requests/{id}", async (event) => {
  const request = event.data?.data();
  if (!request || request.status !== "pending") return;
  const reviewers = getFirestore().collection("communities").doc(request.communityId)
    .collection("members").where("role", "in", ["owner", "admin"]).orderBy("__name__");
  await eachMember(reviewers, (uid) => deliver(event.id, {
    recipientId: uid, kind: "membership", title: "New membership request",
    body: "A neighbor is waiting for a membership decision.", route: `/explore/${request.communityId}`,
  }));
});

export const onCommunityDecision = onDocumentUpdated("community_membership_requests/{id}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after || before?.status !== "pending" || !["approved", "rejected"].includes(after.status)) return;
  await deliver(event.id, {
    recipientId: after.uid, kind: "membership",
    title: after.status === "approved" ? "Membership approved" : "Membership decision",
    body: after.status === "approved" ? "Welcome to your new community." : "This community declined your request.",
    route: `/explore/${after.communityId}`,
  });
});

export const onComment = onDocumentCreated("posts/{postId}/comments/{id}", async (event) => {
  const comment = event.data?.data();
  if (!comment) return;
  const post = getFirestore().collection("posts").doc(event.params.postId);
  const original = (await post.get()).data()?.authorId as string | undefined;
  const parent = comment.parentId
    ? (await post.collection("comments").doc(comment.parentId).get()).data()?.authorId as string | undefined
    : undefined;
  const recipients = new Set([original, parent]);
  recipients.delete(comment.authorId);
  await Promise.all([...recipients].filter((uid): uid is string => typeof uid === "string").map((uid) =>
    deliver(event.id, {
      recipientId: uid, kind: "comment", title: "New discussion activity",
      body: "A neighbor added to the discussion.", route: `/posts/${event.params.postId}`,
    })));
});

export const onLike = onDocumentCreated("posts/{postId}/likes/{uid}", async (event) => {
  const post = await getFirestore().collection("posts").doc(event.params.postId).get();
  const owner = post.get("authorId") as string | undefined;
  if (!owner || owner === event.params.uid) return;
  const cycle = `like-${event.params.postId}-${event.params.uid}`;
  await deliver(cycle, {
    recipientId: owner, kind: "like", title: "A neighbor liked your post",
    body: "Open the post to see the discussion.", route: `/posts/${event.params.postId}`,
  });
});

export const onChatMessage = onDocumentCreated("chats/{chatId}/messages/{messageId}", async (event) => {
  const message = event.data?.data();
  if (!message) return;
  const db = getFirestore();
  const chat = await db.collection("chats").doc(event.params.chatId).get();
  const participants = chat.get("participants") as string[] | undefined;
  if (!participants?.includes(message.senderId)) return;
  const recipient = participants.find((id) => id !== message.senderId);
  if (!recipient) return;
  const blocked = await db.getAll(
    db.collection("users").doc(recipient).collection("blocked").doc(message.senderId),
    db.collection("users").doc(message.senderId).collection("blocked").doc(recipient),
  );
  if (blocked.some((record) => record.exists)) return;
  await deliver(event.id, {
    recipientId: recipient, kind: "message", title: "New message",
    body: "A neighbor sent you a private message.", route: `/messages/chat/${event.params.chatId}`,
  });
});

export const onHelpOffer = onDocumentCreated("help_requests/{helpId}/offers/{uid}", async (event) => {
  const offer = event.data?.data();
  if (!offer) return;
  await deliver(event.id, {
    recipientId: offer.ownerId, kind: "help", title: "Someone offered to help",
    body: "Review the offer on your help request.", route: `/resources/help/${event.params.helpId}`,
  });
});

export const onHelpDecision = onDocumentUpdated("help_requests/{helpId}/offers/{uid}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after || before?.status !== "pending" || !["accepted", "declined"].includes(after.status)) return;
  await deliver(event.id, {
    recipientId: event.params.uid, kind: "help",
    title: after.status === "accepted" ? "Help offer accepted" : "Help offer update",
    body: after.status === "accepted" ? "Your neighbor accepted your offer." : "Your neighbor declined your offer.",
    route: `/resources/help/${event.params.helpId}`,
  });
});

export const onAnnouncement = onDocumentCreated("posts/{postId}", async (event) => {
  const post = event.data?.data();
  if (post?.category !== "announcement") return;
  const members = getFirestore().collection("communities").doc(post.communityId)
    .collection("members").orderBy("__name__");
  await eachMember(members, async (uid) => {
    if (uid === post.authorId) return;
    await deliver(event.id, {
      recipientId: uid, kind: "announcement", title: "Neighborhood announcement",
      body: "Your community has a new announcement.", route: `/posts/${event.params.postId}`,
    });
  });
});

export const onReport = onDocumentCreated("reports/{reportId}", async (event) => {
  const report = event.data?.data();
  if (!report || report.status !== "pending") return;
  const ref = getFirestore().collection("moderation_queue").doc(event.params.reportId);
  await ref.create({ reportId: event.params.reportId, targetType: report.targetType,
    createdAt: FieldValue.serverTimestamp(), status: "pending" }).catch((error: { code?: number }) => {
    if (error.code !== 6) throw error;
  });
});
