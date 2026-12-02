'use strict';

const {fail} = require('./pilot-access');

// Each alternative is a PRIMARY KEY or UNIQUE constraint in the schema.
// A new deletable table must declare its key here before the gateway forwards it.
const keys = {
  chat_messages: [['id']],
  chat_presence: [['user_id']],
  chat_reactions: [['message_id', 'user_id', 'emoji']],
  working_links: [['id']],
  notification_reads: [['id'], ['notification_id', 'user_id']],
  user_groups: [['id']],
  user_group_members: [['id'], ['group_id', 'user_id']],
  user_views: [['user_id', 'dataset']],
  blog_posts: [['id']],
  site_texts: [['key']],
  site_issues: [['id']],
  help_requests: [['id']],
  issue_tags: [['id']],
  segment_tags: [['id']],
  tutorial_practice_examples: [['id']],
  tutorial_practice_waitlist: [['user_id', 'kind']],
  special_badges: [['id']],
  special_badge_awards: [['id'], ['badge_id', 'user_id']],
  pilot_members: [['email']],
};

// These actions already require ownership. Use the verified identity to complete
// the key when the client supplies only the other part (e.g. removing a reaction).
const ownerKeys = new Set(['chat_presence', 'chat_reactions', 'notification_reads', 'user_views', 'tutorial_practice_waitlist']);

function singleDelete(table, query, me) {
  if (ownerKeys.has(table) && !query.has('user_id')) query.set('user_id', 'eq.' + me.id);
  const exact = column => {
    const values = query.getAll(column);
    return values.length === 1 && /^eq\..+$/u.test(values[0]);
  };
  if (!Object.hasOwn(keys, table) || !keys[table].some(key => key.every(exact))) {
    fail(400, 'Choose a single row by its complete key.');
  }
  return {table, method: 'DELETE', query};
}

module.exports = {singleDelete};
