const { chromium } = require("playwright");

// ===============================
// 🧹 PARSE DETAILS
// ===============================
function parseDetails(list) {
  const data = {};

  for (let i = 0; i < list.length; i += 2) {
    const key = list[i];
    const value = list[i + 1];

    if (!key || !value) continue;

    const cleanKey = key
      .toLowerCase()
      .replace(/[^a-z]+/g, "_")
      .replace(/^_|_$/g, "");

    data[cleanKey] = value;
  }

  return data;
}

// ===============================
// 💰 PRICE CLEAN (FIXED + REALISTIC)
// ===============================
function extractNumber(text) {
  if (!text) return null;

  text = text.toLowerCase();

  let num = parseFloat(text.replace(/[^0-9.]/g, ""));

  if (!num) return null;

  // 💡 detect scale
  if (text.includes("lakh") || text.includes("lac")) {
    num = num * 100000;
  } else if (text.includes("crore")) {
    num = num * 10000000;
  }

  // ❗ sanity filter
  if (num < 300000 || num > 100000000) return null;

  return Math.round(num);
}

// ===============================
// 📅 YEAR
// ===============================
function extractYear(title) {
  return title.match(/\b(19|20)\d{2}\b/)?.[0] || null;
}

// ===============================
// 💵 FORMAT PKR (Lakh / Crore)
// ===============================
function formatPKR(value) {
  if (!value) return "0";

  if (value >= 10000000) {
    return (value / 10000000).toFixed(2) + " Crore";
  } else if (value >= 100000) {
    return (value / 100000).toFixed(2) + " Lakh";
  } else {
    return value.toString();
  }
}

// ===============================
// 🚗 SCRAPE SINGLE CAR
// ===============================
async function scrapeCar(page, url) {
  await page.goto(url, {
    waitUntil: "domcontentloaded",
    timeout: 60000
  });

  await page.waitForSelector(".price-box", {
    timeout: 60000
  });

  const priceText = await page
    .locator(".price-box")
    .innerText()
    .catch(() => "");

  const price = extractNumber(priceText);

  const mileage = await page
    .locator("span.engine-icon.millage + p")
    .innerText()
    .catch(() => null);

  const title = await page
    .locator("#scroll_car_info h1")
    .innerText()
    .catch(() => "");

  const year = extractYear(title);

  const detailsList = await page
    .locator("#scroll_car_detail li")
    .allInnerTexts()
    .catch(() => []);

  const details = parseDetails(detailsList);

  return {
    url,
    title,
    price,
    mileage,
    year,
    ...details
  };
}

// ===============================
// 🔥 GET LISTING URLS
// ===============================
async function getListingUrls(page, searchUrl) {
  await page.goto(searchUrl, {
    waitUntil: "domcontentloaded",
    timeout: 60000
  });

  await page.waitForTimeout(4000);

  const urls = await page.evaluate(() => {
    return Array.from(
      document.querySelectorAll("a.car-name.ad-detail-path")
    )
      .map(a => a.href)
      .filter(Boolean);
  });

  return urls.slice(0, 15);
}

// ===============================
// 📊 SAFE STATS ENGINE
// ===============================
function calculateStats(prices) {
  const valid = prices.filter(
    p => typeof p === "number" && !isNaN(p)
  );

  if (valid.length === 0) {
    return {
      average: 0,
      median: 0,
      min: 0,
      max: 0,
      sample_size: 0
    };
  }

  const avg =
    valid.reduce((a, b) => a + b, 0) / valid.length;

  const sorted = [...valid].sort((a, b) => a - b);

  const median =
    sorted[Math.floor(sorted.length / 2)];

  return {
    average: Math.round(avg),
    median,
    min: sorted[0],
    max: sorted[sorted.length - 1],
    sample_size: valid.length
  };
}

// ===============================
// 🚀 MAIN ENGINE
// ===============================
(async () => {
  const browser = await chromium.launch({
    headless: false
  });

  const page = await browser.newPage();

  try {
    const searchUrl =
      "https://www.pakwheels.com/used-cars/search/-/?q=honda+civic+2017+lahore";

    console.log("Fetching listing URLs...");

    const urls = await getListingUrls(page, searchUrl);

    console.log("Found Cars:", urls.length);

    const results = [];

    for (const url of urls) {
      console.log("Scraping:", url);

      try {
        const car = await scrapeCar(page, url);

        if (car.price) {
          results.push(car);
          console.log(
            "Done:",
            car.title,
            "Price:",
            formatPKR(car.price)
          );
        } else {
          console.log("Skipped invalid price");
        }
      } catch (err) {
        console.log("Failed car:", url);
      }
    }

    // ===============================
    // 📊 FINAL DATA
    // ===============================
    console.log("\n===============================");
    console.log("📊 FINAL MARKET DATA");
    console.log("===============================\n");

    console.log(JSON.stringify(results, null, 2));

    // ===============================
    // 📈 MARKET STATS
    // ===============================
    const prices = results.map(c => c.price);

    const stats = calculateStats(prices);

    console.log("\n===============================");
    console.log("📊 MARKET STATS (PKR)");
    console.log("===============================\n");

    console.log({
      average: formatPKR(stats.average),
      median: formatPKR(stats.median),
      min: formatPKR(stats.min),
      max: formatPKR(stats.max),
      sample_size: stats.sample_size
    });

  } catch (err) {
    console.error("Scraping Error:", err);
  } finally {
    await browser.close();
  }
})();