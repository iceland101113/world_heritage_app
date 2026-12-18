import { beforeEach, describe, expect, it, vi } from "vitest";
import { setActivePinia, createPinia } from 'pinia';
import axios from 'axios';
import { useStore } from '../main';

vi.mock('axios', () => ({ default: { get: vi.fn() } }));

describe("useStore", () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    vi.clearAllMocks();
  });

  it("starts with empty lists", () => {
    const store = useStore();

    expect(store.heritages).toEqual([]);
    expect(store.countries).toEqual([]);
    expect(store.regions).toEqual([]);
  });

  it("fetchData requests the given locale and stores the response", async () => {
    const response = {
      data: [{ unique_number: 1, name: 'Versailles' }],
      countries: [{ name: 'France', region: 'Europe' }],
      regions: [{ name: 'Europe' }],
    };
    axios.get.mockResolvedValue({ data: response });
    const store = useStore();

    await store.fetchData('fr');

    expect(axios.get).toHaveBeenCalledWith('/api/v1/world_heritages?locale=fr');
    expect(store.heritages).toEqual(response.data);
    expect(store.countries).toEqual(response.countries);
    expect(store.regions).toEqual(response.regions);
  });

  it("fetchData leaves state unchanged and rejects when the request fails", async () => {
    axios.get.mockRejectedValue(new Error('Network Error'));
    const store = useStore();

    await expect(store.fetchData('en')).rejects.toThrow('Network Error');
    expect(store.heritages).toEqual([]);
  });
});
