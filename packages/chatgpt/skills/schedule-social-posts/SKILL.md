---
name: schedule-social-posts
description: Draft, schedule and publish social media posts with Schedule & Chill, and check how they performed. Use when the user wants to write a post for YouTube, TikTok, LinkedIn, Instagram, a Facebook Page, Bluesky, Mastodon or another connected account, see their post queue, pick a posting time, attach media, or read post analytics.
---

# Schedule social posts

Use the Schedule & Chill tools to manage the user's social media posts.

## Before you write a post

1. Call `get_accounts` first. Post only to the accounts it returns. Platforms differ per user.
2. If a call returns `platform_unavailable`, do not retry that platform. Use one from `available_platforms`.
3. Call `get_capabilities` before you send `platform_options`. Unknown option keys are dropped without an error.

## Save drafts by default

- `schedule_post` needs a `when` value: `"draft"`, `"now"`, `"next_slot"` or an ISO-8601 time.
- If the user has not clearly asked to publish, use `"draft"` and show them the draft.
- Call `get_queue_slots` to show real open times. Slots are not reserved, so for one post prefer `"next_slot"`.

## Ask before anything that cannot be undone

- `publish_now` and `retry_post` send right away and cannot be undone. Confirm with the user first and name the accounts.
- `cancel_post` and `delete_post` can be undone with `restore_post`. Still confirm before you remove more than one post.

## Read the queue and the results

- Use `list_posts` with a `status` filter: `scheduled`, `draft`, `published`, `failed` or `all`.
- `content_preview` is cut to 100 characters. Call `get_post` for the full text before you edit with `update_post`.
- Use `get_analytics` for reach and engagement, and `get_stats` for post counts. Report only the numbers the tools return.

## Media

- Call `upload_media` with a URL or a file, then pass the returned id in `media_ids`.
- Call `list_asset_vocabulary` before you filter `browse_media` by tag.

## Not supported

- LinkedIn company pages, Threads and Pinterest are not supported. If the user asks for them, say so and offer their connected accounts instead.
- Instagram works with Business and Creator accounts only, and every Instagram post needs a photo or a video.
- Facebook means a Page the user manages. Personal profiles and groups are not supported.
