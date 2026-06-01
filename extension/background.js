// ── Environment URLs ──────────────────────────────────────────
// Backend API : http://192.168.56.103/api
// Frontend FE : http://192.168.56.104:3000

const API_URL = "http://192.168.56.103/api/blacklist/";
const REDIRECT_URL = "http://192.168.56.104:3000/hold-on";

async function fetchAndSyncRules() {
  try {
    const response = await fetch(API_URL);

    if (!response.ok) {
      throw new Error(`API error: ${response.status}`);
    }

    const data = await response.json();
    const domains = data.domains || [];

    const newRules = domains.map((domain, index) => ({
      id: index + 1,
      priority: 1,
      action: {
        type: "redirect",
        redirect: { url: REDIRECT_URL }
      },
      condition: {
        urlFilter: `||${domain}^`,
        resourceTypes: ["main_frame"]
      }
    }));

    const oldRules = await chrome.declarativeNetRequest.getDynamicRules();
    const oldRuleIds = oldRules.map(rule => rule.id);

    await chrome.declarativeNetRequest.updateDynamicRules({
      removeRuleIds: oldRuleIds,
      addRules: newRules
    });

    console.log(`Successfully synced ${newRules.length} block rules.`);
    console.log(newRules);
  } catch (error) {
    console.error("Failed to sync blacklist rules:", error);
  }
}

chrome.runtime.onStartup.addListener(fetchAndSyncRules);
chrome.runtime.onInstalled.addListener(fetchAndSyncRules);

chrome.alarms.create("syncBlacklist", { periodInMinutes: 60 });
chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === "syncBlacklist") {
    fetchAndSyncRules();
  }
});