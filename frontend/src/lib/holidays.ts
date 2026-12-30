// 日本の祝日。祝日法の決まりから計算する(2019年より前は扱わない)
const FIRST_YEAR = 2019;

const pad = (value: number) => String(value).padStart(2, "0");
const toKey = (date: Date) =>
  `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;

/** month の、第 nth 月曜日 */
function monday(year: number, month: number, nth: number) {
  const first = new Date(year, month - 1, 1).getDay();
  return 1 + ((8 - first) % 7) + (nth - 1) * 7;
}

// 春分と秋分は近似式で求める。正式な日付は、前の年の2月に発表される
function equinox(year: number, base: number) {
  const passed = year - 1980;
  return Math.floor(base + 0.242194 * passed - Math.floor(passed / 4));
}

/** 「国民の祝日」そのもの。振替休日などは含めない */
function nationalHolidays(year: number) {
  // 2020年と2021年は、東京オリンピックのために一部の日付が移された
  const moved: Record<number, [number, number][]> = {
    2020: [
      [7, 23],
      [7, 24],
      [8, 10],
    ],
    2021: [
      [7, 22],
      [7, 23],
      [8, 8],
    ],
  };
  const [marine, sports, mountain] = moved[year] ?? [
    [7, monday(year, 7, 3)],
    [10, monday(year, 10, 2)],
    [8, 11],
  ];

  const list: [number, number, string][] = [
    [1, 1, "元日"],
    [1, monday(year, 1, 2), "成人の日"],
    [2, 11, "建国記念の日"],
    [3, equinox(year, 20.8431), "春分の日"],
    [4, 29, "昭和の日"],
    [5, 3, "憲法記念日"],
    [5, 4, "みどりの日"],
    [5, 5, "こどもの日"],
    [...marine, "海の日"],
    [...mountain, "山の日"],
    [9, monday(year, 9, 3), "敬老の日"],
    [9, equinox(year, 23.2488), "秋分の日"],
    [...sports, year === 2019 ? "体育の日" : "スポーツの日"],
    [11, 3, "文化の日"],
    [11, 23, "勤労感謝の日"],
  ];
  if (year >= 2020) list.push([2, 23, "天皇誕生日"]);
  if (year === 2019) list.push([5, 1, "天皇の即位の日"], [10, 22, "即位礼正殿の儀"]);

  return new Map(list.map(([month, day, name]) => [toKey(new Date(year, month - 1, day)), name]));
}

/** その年の休日。日付(YYYY-MM-DD)と名前 */
export function holidaysOf(year: number) {
  if (year < FIRST_YEAR) return new Map<string, string>();

  const national = nationalHolidays(year);
  const all = new Map(national);
  for (const key of national.keys()) {
    const [, month, day] = key.split("-").map(Number);
    const at = (offset: number) => new Date(year, month - 1, day + offset);

    // 祝日が日曜日なら、次の祝日でない日が振替休日
    if (at(0).getDay() === 0) {
      let offset = 1;
      while (national.has(toKey(at(offset)))) offset++;
      all.set(toKey(at(offset)), "振替休日");
    }
    // 祝日に挟まれた日は、国民の休日
    const between = at(1);
    if (!national.has(toKey(between)) && between.getDay() !== 0 && national.has(toKey(at(2)))) {
      all.set(toKey(between), "国民の休日");
    }
  }
  return all;
}
