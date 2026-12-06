from playwright.sync_api import sync_playwright


def export_WoS(save_dir:str,
               port:int=9222,
               file_na:str|None = None) -> None:
    
    with sync_playwright() as p:
      
      browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
      context = browser.contexts[0]
      
      page = next(
        (pg for pg in context.pages if pg.url.startswith("https://webofscience.clarivate.cn/wos/alldb/summary/")),
        None
      )
           
      export_button = page.locator("#export-trigger-btn")
      
      if export_button.get_attribute("aria-expanded") == "false":
        export_button.click()
      
      page.locator("#exportToRisButton").click()
      
      (page.locator('input[name="outputMethodType"][value="fromRange"]')
        .check())
      
      from_input = page.locator('input[name="markFrom"][type="number"]')
      to_input = page.locator('input[name="markTo"][type="number"]')
      

      from_input.fill("1")
      to_input.fill("1000")
      
      dropdown = (page.locator('div.window[cdktrapfocus]')
                    .locator('button[type="button"][role="combobox"]'))
      
      if dropdown.get_attribute("aria-expanded") == "false":
        dropdown.click()
      
      page.locator("#option-authorTitleSourceAbstract").click()
      
      with page.expect_download(timeout=0) as download_info:
        (page.locator("#exportButton")
          .click())
      
      download = download_info.value
    
      download.save_as(f"{save_dir}/{file_na}.ris")
    
    return None

def export_pubmed(save_dir:str,
                  port:int=9222,
                  file_na:str|None = None) -> None:
    
    with sync_playwright() as p:
    
      browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
      context = browser.contexts[0]
      
      page = next(
        (pg for pg in context.pages if pg.url.startswith("https://pubmed.ncbi.nlm.nih.gov/?term=")),
        None
      )
      
      save_button = page.locator("#save-results-panel-trigger")
      
      if save_button.get_attribute("aria-expanded") == "false":
        save_button.click()
      
      (page.locator("#save-action-selection")
        .select_option(value="all-results"))
      
      (page.locator("#save-action-format")
        .select_option(value="pubmed-text"))
      
      with page.expect_download(timeout=0) as download_info:
        (page.get_by_role("button", name="Create file", exact=True)
          .click())
      
      download = download_info.value
    
      download.save_as(f"{save_dir}/{file_na}.ris")
      
    return None
  
  
def export_scopus(save_dir:str,
                  port:int=9222,
                  file_na:str|None = None) -> None:
  
  with sync_playwright() as p:
    
    browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
    context = browser.contexts[0]
    
    page = next(
      (pg for pg in context.pages if pg.url.startswith("https://www.scopus.com/pages/search/publications?searchId=")),
      None
    )
    
    export_button = (
        page.get_by_test_id("primary-toolbar")
        .get_by_role("button", name="Export")
    )

    if export_button.get_attribute("aria-expanded") == "false":
        export_button.click()

    page.get_by_test_id("export-to-ris").click()

    dialog = page.get_by_role("dialog")

    radio = dialog.locator("#select-range")
    radio.check()

    to_input = dialog.get_by_test_id("input-range-to")

    max_value = to_input.get_attribute("max")
    to_input.fill(max_value)

    dialog.locator('input#field_group_abstact').check()
    
    submit_button = dialog.get_by_test_id("submit-export-button")
    
    with page.expect_download(timeout=0) as download_info:
      submit_button.click()
    
    download = download_info.value
    
    download.save_as(f"{save_dir}/{file_na}.ris")
    
  return None

def searching_limitation_scopus(page,
                                from_year:int|None=None,
                                to_year:int|None=None,
                                language:list|None=None,
                                document_type:list|None=None) -> None:

  if (from_year is not None) and (to_year is not None):
    input_from = page.locator('input[data-testid="input-range-from"]')
    input_from.fill(f"{from_year}")
    
    input_to = page.locator('input[data-testid="input-range-to"]')
    input_to.fill(f"{to_year}")
    
    page.locator('button[data-testid="apply-facet-range"]').click()
  
  if document_type is not None:
    document_type_lower = [str(x).lower() for x in document_type]

    if any(item in document_type_lower for item in ["article", "review"]):
      document_type_section = page.locator('#document-type-section')
      show_all_button = document_type_section.locator('button[data-testid="show-all-button"]')

      if show_all_button.count() > 0:
        show_all_button.click()
        document_type_show_all = page.locator('[role="dialog"][aria-modal="true"]')

        if "article" in document_type_lower:
          document_type_show_all.locator('[data-testid="facet-option-ar"]').click()
        if "review" in document_type_lower:
          document_type_show_all.locator('[data-testid="facet-option-re"]').click()

        document_type_show_all.locator('button[data-testid="Limit to"]').click()

      else:
        document_type_show_all = document_type_section

        if "article" in document_type_lower:
          document_type_show_all.locator('[data-testid="facet-option-ar"]').click()
        if "review" in document_type_lower:
          document_type_show_all.locator('[data-testid="facet-option-re"]').click()

        page.get_by_test_id("Limit to").click()
               
  if language is not None:  # noqa: SIM102
    if any(item in language.lower() for item in ["english"]):
      language_section = page.locator('#language-section')

      show_all_button = language_section.locator('button[data-testid="show-all-button"]')

      if show_all_button.count() > 0:
        show_all_button.click()
        language_section_show_all = page.locator('[role="dialog"][aria-modal="true"]')
        language_section_show_all.wait_for(state="visible",
                                           timeout=10000)

        if "english" in language.lower():
          language_section_show_all.locator('[data-testid="facet-option-English"]').click()

        language_section_show_all.locator('button[data-testid="Limit to"]').click()

      else:
        language_section_show_all = language_section

        if "english" in language.lower():
          language_section_show_all.locator('[data-testid="facet-option-English"]').click()

        page.get_by_test_id("Limit to").click()

  return None

def searching_limitation_WoS(page,
                             from_year:int|None=None,
                             to_year:int|None=None,
                             language:list|None=None,
                             document_type:list|None=None) -> None:

  return None