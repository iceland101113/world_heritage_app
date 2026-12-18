import { mount } from "@vue/test-utils";
import { describe, expect, it } from "vitest";
import { createI18n } from "vue-i18n";
import ApiDocs from '../ApiDocs.vue';
import Heritages from '../api_documents/Heritages.vue';
import Introduction from '../api_documents/Introduction.vue';

const mountApiDocs = (locale = 'en') => {
  const i18n = createI18n({
    legacy: false,
    locale: "en",
    fallbackLocale: "en",
    missingWarn: false,
    fallbackWarn: false,
    messages: { en: {}, fr: {}, "zh-TW": {} },
  });

  return mount(ApiDocs, {
    global: { plugins: [i18n] },
    props: { locale_params: locale },
  });
};

describe("ApiDocs", () => {
  it("shows the Introduction by default", () => {
    const wrapper = mountApiDocs();

    expect(wrapper.findComponent(Introduction).exists()).toBe(true);
    expect(wrapper.findComponent(Heritages).exists()).toBe(false);
  });

  it("switches to Heritages when the side bar link is clicked", async () => {
    const wrapper = mountApiDocs();

    await wrapper.findAll('.side-bar .nav-item')[1].trigger('click');

    expect(wrapper.findComponent(Heritages).exists()).toBe(true);
    expect(wrapper.findComponent(Introduction).exists()).toBe(false);
  });

  it("switches back to the Introduction", async () => {
    const wrapper = mountApiDocs();

    const [introductionLink, heritagesLink] = wrapper.findAll('.side-bar .nav-item');
    await heritagesLink.trigger('click');
    await introductionLink.trigger('click');

    expect(wrapper.findComponent(Introduction).exists()).toBe(true);
    expect(wrapper.findComponent(Heritages).exists()).toBe(false);
  });

  it("sets the i18n locale from the locale_params prop", () => {
    const wrapper = mountApiDocs('fr');

    expect(wrapper.vm.$i18n.locale).toBe('fr');
  });
});
