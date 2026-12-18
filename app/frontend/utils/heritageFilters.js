// Pure filtering helpers for the Home page, kept out of the component so they
// can be tested without Leaflet or a DOM.

// country and region are the { name } objects the dropdowns hold, or null.
export function filterByLocation(heritages, { country = null, region = null } = {}) {
  return heritages.filter((heritage) =>
    (!country || heritage.country == country.name) &&
    (!region || heritage.region == region.name)
  );
}

export function countriesInRegion(countries, region) {
  if (!region) return countries;
  return countries.filter((country) => country.region == region.name);
}

// Heritages that share a map marker's position.
export function heritagesAt(heritages, { latitude, longitude }) {
  return heritages.filter((heritage) =>
    heritage.latitude == latitude && heritage.longitude == longitude
  );
}

export function categoryCounts(heritages) {
  const count = (category) => heritages.filter((h) => h.category == category).length;
  return {
    total: heritages.length,
    natural: count('Natural'),
    cultural: count('Cultural'),
    mixed: count('Mixed'),
  };
}

// Where to center the map for a list: its first heritage, or [0, 0] if empty.
export function mapCenter(heritages) {
  if (heritages.length === 0) return [0, 0];
  return [heritages[0].latitude, heritages[0].longitude];
}
