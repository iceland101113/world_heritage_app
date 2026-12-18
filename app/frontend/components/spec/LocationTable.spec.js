import { mount } from "@vue/test-utils";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { createI18n } from "vue-i18n";
import LocationTable from '../home/LocationTable.vue';

const heritage = (unique_number, name) => ({ unique_number, name, country: 'X', short_description: '' });

// 12 heritages, deliberately out of order; unique_number 2 must sort before 10.
const location = [
  heritage(10, 'Ten'), heritage(2, 'Two'), heritage(1, 'Great Barrier Reef'),
  heritage(12, 'Twelve'), heritage(3, 'Three'), heritage(11, 'Eleven'),
  heritage(4, 'Four'), heritage(5, 'Five'), heritage(6, 'Six'),
  heritage(7, 'Seven'), heritage(8, 'Eight'), heritage(9, 'Nine'),
];

const toggleRowExpansion = vi.fn();

const mountTable = (props = {}) => {
  const i18n = createI18n({ legacy: false, locale: 'en', missingWarn: false, fallbackWarn: false, messages: { en: {} } });

  return mount(LocationTable, {
    props: { location, openrow: false, ...props },
    global: {
      plugins: [i18n],
      stubs: {
        'el-input': { name: 'ElInput', props: ['modelValue'], emits: ['update:modelValue'], template: '<input />' },
        'el-table-column': true,
        'el-pagination': true,
        'el-table': { template: '<div />', methods: { toggleRowExpansion } },
      },
    },
  });
};

const numbers = (rows) => rows.map(r => r.unique_number);

describe("LocationTable", () => {
  beforeEach(() => {
    toggleRowExpansion.mockClear();
  });

  describe("search", () => {
    it("shows everything when the query is blank or whitespace", async () => {
      const wrapper = mountTable();
      await wrapper.setData({ searchQuery: '   ' });

      expect(wrapper.vm.filteredList).toHaveLength(12);
    });

    it("searches as the user types in the search box", async () => {
      const wrapper = mountTable();

      await wrapper.findComponent({ name: 'ElInput' }).vm.$emit('update:modelValue', 'two');

      expect(wrapper.vm.searchQuery).toBe('two');
      expect(numbers(wrapper.vm.tableData)).toEqual([2]);
    });

    it("matches names case-insensitively", async () => {
      const wrapper = mountTable();
      await wrapper.setData({ searchQuery: 'BARRIER' });

      expect(numbers(wrapper.vm.filteredList)).toEqual([1]);
    });

    it("matches part of a unique_number", async () => {
      const wrapper = mountTable();
      await wrapper.setData({ searchQuery: '1' });

      expect(numbers(wrapper.vm.filteredList)).toEqual(expect.arrayContaining([1, 10, 11, 12]));
      expect(wrapper.vm.filteredList).toHaveLength(4);
    });

    it("skips rows without a name instead of throwing", async () => {
      const wrapper = mountTable({ location: [{ unique_number: 99, name: null }] });
      await wrapper.setData({ searchQuery: 'abc' });

      expect(wrapper.vm.filteredList).toEqual([]);
    });

    it("emits search-change with the filtered list", async () => {
      const wrapper = mountTable();
      await wrapper.setData({ searchQuery: 'two' });

      expect(numbers(wrapper.emitted('search-change').at(-1)[0])).toEqual([2]);
    });

    it("goes back to page 1 when the query changes", async () => {
      const wrapper = mountTable();
      wrapper.vm.handleCurrentChange(3);
      await wrapper.setData({ searchQuery: 't' });

      expect(wrapper.vm.currentPage).toBe(1);
    });
  });

  describe("pagination", () => {
    it("sorts by unique_number numerically and shows 5 rows per page", () => {
      const wrapper = mountTable();

      expect(wrapper.vm.total).toBe(12);
      expect(numbers(wrapper.vm.tableData)).toEqual([1, 2, 3, 4, 5]);
    });

    it("shows the requested page", () => {
      const wrapper = mountTable();
      wrapper.vm.handleCurrentChange(2);

      expect(numbers(wrapper.vm.tableData)).toEqual([6, 7, 8, 9, 10]);
    });

    it("shows a partial last page", () => {
      const wrapper = mountTable();
      wrapper.vm.handleCurrentChange(3);

      expect(numbers(wrapper.vm.tableData)).toEqual([11, 12]);
    });

    it("hides pagination when there are fewer than 5 rows", () => {
      const wrapper = mountTable({ location: location.slice(0, 4) });

      expect(wrapper.find('.example-pagination-block').exists()).toBe(false);
    });

    it("goes back to page 1 when the location prop changes", async () => {
      const wrapper = mountTable();
      wrapper.vm.handleCurrentChange(3);
      await wrapper.setProps({ location: location.slice(0, 7) });

      expect(wrapper.vm.currentPage).toBe(1);
      expect(wrapper.vm.total).toBe(7);
      // location.slice(0, 7) holds 10, 2, 1, 12, 3, 11, 4
      expect(numbers(wrapper.vm.tableData)).toEqual([1, 2, 3, 4, 10]);
    });
  });

  describe("row expansion", () => {
    it("emits zoom-to-location with the row and collapses the other rows", () => {
      const wrapper = mountTable();
      const [a, b] = location;

      wrapper.vm.handleExpandChange(a, [b, a]);

      expect(toggleRowExpansion).toHaveBeenCalledTimes(1);
      expect(toggleRowExpansion).toHaveBeenCalledWith(b, false);
      expect(wrapper.emitted('zoom-to-location')).toEqual([[a]]);
    });

    it("emits zoom-to-location with null when a row is collapsed", () => {
      const wrapper = mountTable();

      wrapper.vm.handleExpandChange(location[0], []);

      expect(wrapper.emitted('zoom-to-location')).toEqual([[null]]);
    });

    it("ignores expand-change events fired while collapsing other rows", () => {
      const wrapper = mountTable();
      toggleRowExpansion.mockImplementation((row) => wrapper.vm.handleExpandChange(row, []));

      wrapper.vm.handleExpandChange(location[0], [location[1], location[0]]);

      expect(wrapper.emitted('zoom-to-location')).toEqual([[location[0]]]);
      toggleRowExpansion.mockReset();
    });
  });
});
