import { describe, expect, it } from "vitest";
import { filterByLocation, countriesInRegion, heritagesAt, categoryCounts, mapCenter } from '../heritageFilters';

const reef = { unique_number: 1, country: 'Australia', region: 'Asia', category: 'Natural', latitude: -18, longitude: 147 };
const opera = { unique_number: 2, country: 'Australia', region: 'Asia', category: 'Cultural', latitude: -33.8, longitude: 151.2 };
const fuji = { unique_number: 3, country: 'Japan', region: 'Asia', category: 'Cultural', latitude: 35.3, longitude: 138.7 };
const versailles = { unique_number: 4, country: 'France', region: 'Europe', category: 'Cultural', latitude: 48.8, longitude: 2.1 };
const pyrenees = { unique_number: 5, country: 'France', region: 'Europe', category: 'Mixed', latitude: 42.7, longitude: 0 };
const heritages = [reef, opera, fuji, versailles, pyrenees];

describe("filterByLocation", () => {
  it("returns everything when neither country nor region is set", () => {
    expect(filterByLocation(heritages, {})).toEqual(heritages);
    expect(filterByLocation(heritages, { country: null, region: null })).toEqual(heritages);
    expect(filterByLocation(heritages)).toEqual(heritages);
  });

  it("filters by country", () => {
    expect(filterByLocation(heritages, { country: { name: 'Australia' } })).toEqual([reef, opera]);
  });

  it("filters by region", () => {
    expect(filterByLocation(heritages, { region: { name: 'Europe' } })).toEqual([versailles, pyrenees]);
  });

  it("filters by country and region together", () => {
    expect(filterByLocation(heritages, { country: { name: 'Japan' }, region: { name: 'Asia' } })).toEqual([fuji]);
  });

  it("returns nothing when the country is not in the region", () => {
    expect(filterByLocation(heritages, { country: { name: 'France' }, region: { name: 'Asia' } })).toEqual([]);
  });
});

describe("countriesInRegion", () => {
  const countries = [
    { name: 'Australia', region: 'Asia' },
    { name: 'Japan', region: 'Asia' },
    { name: 'France', region: 'Europe' },
  ];

  it("returns every country when no region is set", () => {
    expect(countriesInRegion(countries, null)).toEqual(countries);
  });

  it("returns only the region's countries", () => {
    expect(countriesInRegion(countries, { name: 'Europe' })).toEqual([{ name: 'France', region: 'Europe' }]);
  });
});

describe("heritagesAt", () => {
  it("returns heritages at the exact position", () => {
    const sameSpot = { ...reef, unique_number: 99 };

    expect(heritagesAt([...heritages, sameSpot], { latitude: -18, longitude: 147 })).toEqual([reef, sameSpot]);
  });

  it("matches numbers and numeric strings, as the API returns decimals as strings", () => {
    expect(heritagesAt(heritages, { latitude: '-18.0', longitude: '147.0' })).toEqual([reef]);
  });

  it("returns nothing for an unknown position", () => {
    expect(heritagesAt(heritages, { latitude: 1, longitude: 1 })).toEqual([]);
  });
});

describe("categoryCounts", () => {
  it("counts each category", () => {
    expect(categoryCounts(heritages)).toEqual({ total: 5, natural: 1, cultural: 3, mixed: 1 });
  });

  it("returns zeros for an empty list", () => {
    expect(categoryCounts([])).toEqual({ total: 0, natural: 0, cultural: 0, mixed: 0 });
  });
});

describe("mapCenter", () => {
  it("uses the first heritage's position", () => {
    expect(mapCenter([versailles, reef])).toEqual([48.8, 2.1]);
  });

  it("falls back to [0, 0] for an empty list", () => {
    expect(mapCenter([])).toEqual([0, 0]);
  });
});
