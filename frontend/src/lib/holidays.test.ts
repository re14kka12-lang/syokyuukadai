import { describe, expect, it } from "vitest";
import { holidaysOf } from "./holidays";

const days = (year: number) => [...holidaysOf(year).keys()].sort().map((date) => date.slice(5));

describe("祝日", () => {
  it("2026年は、振替休日と国民の休日を含めて18日", () => {
    expect(days(2026)).toEqual(
      [
        ["01-01", "01-12", "02-11", "02-23", "03-20", "04-29"],
        ["05-03", "05-04", "05-05", "05-06", "07-20", "08-11"],
        ["09-21", "09-22", "09-23", "10-12", "11-03", "11-23"],
      ].flat(),
    );
    expect(holidaysOf(2026).get("2026-09-22")).toBe("国民の休日");
  });

  it("日曜日の祝日は、次の日が振替休日になる", () => {
    expect(holidaysOf(2027).get("2027-03-22")).toBe("振替休日");
  });

  it("即位と東京オリンピックで変わった年", () => {
    expect(days(2019)).toEqual(expect.arrayContaining(["04-30", "05-01", "05-02", "10-22"]));
    expect(days(2019)).not.toContain("02-23");
    expect(days(2021)).toEqual(expect.arrayContaining(["07-22", "07-23", "08-08", "08-09"]));
    expect(days(2021)).not.toContain("10-11");
  });
});
