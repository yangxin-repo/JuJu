
import subprocess
import sys
import uuid

from playwright.sync_api import sync_playwright

from Python.utils_browser_control import (
  export_pubmed,
  export_scopus,
  export_WoS,
  searching_limitation_scopus,
)


def start_chrome(chrome_path:str,
                  user_data_dir:str,
                  port:int=9222) -> None:
  
  command = [
    chrome_path,
    f"--remote-debugging-port={port}",
    f"--user-data-dir={user_data_dir}",
    "--no-first-run",
    "--no-default-browser-check",
    "--new-window"
    ]
    
  subprocess.Popen(
    command,
    stdin=subprocess.DEVNULL,
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
    close_fds=True,
    creationflags=subprocess.CREATE_NEW_PROCESS_GROUP
        )
  
  return None

def open_page(url:str,
              port:int=9222,
              new_page:bool=True) -> None:
                
  with sync_playwright() as p:
    
    browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")

    context = browser.contexts[0]
    
    if new_page:
        
      page = context.new_page()

      page.goto(url)
        
    else:
      
      page = context.pages[-1]
      
      page.goto(url)
    
    return None
    
def searching(query:str,
              repo:str,
              port:int=9222,
              new_page:bool=True) -> None:
  
  if repo == "scopus":
    searching_url = "https://www.scopus.com/pages/search/publications?type=advanced"
  elif repo == "pubmed":
    searching_url = "https://pubmed.ncbi.nlm.nih.gov/advanced/"
  elif repo == "WoS":
    searching_url = "https://webofscience.clarivate.cn/wos/alldb/advanced-search"
    
  open_page(url=searching_url,
            port=port,
            new_page=new_page)
  
  with sync_playwright() as p:
    
    browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
    context = browser.contexts[0]
    
    page = next(
      (pg for pg in context.pages if pg.url == searching_url),
      None
      )
      
    if repo == "scopus":
    
      page.get_by_test_id("clear-search-form").click()
      
      query_input = page.locator('.QueryEditor_queryEditor__mhiBU .native-edit-context')
      
      query_input.wait_for(state="visible")
      query_input.click(force=True)
      page.keyboard.insert_text(query)
      
      page.get_by_test_id("advanced-search-button").click()
      
      (page.get_by_test_id("primary-toolbar")
        .get_by_role("button", name="Export")
        .wait_for(state="visible",timeout=30000))
    
    elif repo == "pubmed":
      
      search_box = page.locator("#query-box-input")
      search_box.fill(query)
      
      page.locator("button.search-btn").click()
      
      (page.locator("#save-results-panel-trigger")
        .wait_for(state="visible",timeout=30000))
    
    elif repo == "WoS":
      search_box = page.locator("#advancedSearchInputArea")
      search_box.fill(query)
      
      page.locator('button[data-ta="run-search"]').click()
      
      (page.locator("#export-trigger-btn")
        .wait_for(state="visible",timeout=30000))
    
  return None

def searching_limitation(repo:str,
                         from_year:int|None=None,
                         to_year:int|None=None,
                         language:list|None=None,
                         document_type:list|None=None,
                         port:int=9222) -> None:
    if ((from_year is None) and
        (to_year is None) and 
        (language is None) and 
        (document_type is None)) :
          return None
        
    if repo == "scopus":
      searching_url = "https://www.scopus.com/pages/search/publications?searchId="
    elif repo == "pubmed":
      searching_url = "https://pubmed.ncbi.nlm.nih.gov/advanced/"
    elif repo == "WoS":
      searching_url = "https://webofscience.clarivate.cn/wos/alldb/advanced-search"
      
    with sync_playwright() as p:  
      
      browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
      context = browser.contexts[0]
      
      page = next(
        (pg for pg in context.pages if pg.url.startswith(searching_url)),
        None
      )
      
      if repo == "scopus":
       searching_limitation_scopus(page = page,
                                   from_year = from_year,
                                   to_year = to_year,
                                   language = language,
                                   document_type = document_type)
      
    return None
  
def export(save_dir:str,
           repo:str,
           port:int=9222,
           file_na:str|None = None) -> None:
    
    if file_na is None:
      file_na = uuid.uuid4()
    
    if repo == "scopus":
      export_scopus(save_dir=save_dir,
                    port=port,
                    file_na=file_na)
    elif repo == "pubmed":
      export_pubmed(save_dir=save_dir,
                    port=port,
                    file_na=file_na)
    elif repo == "WoS":
      export_WoS(save_dir=save_dir,
                 port=port,
                 file_na=file_na)
    
    return None

def start_save_monitor(script:str,
                       port:int,
                       shiny_url:str,
                       filename:str) -> int:

  process = subprocess.Popen(
        [
            sys.executable,
            script,
            str(port),
            shiny_url,
            filename
        ],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        creationflags=subprocess.CREATE_NO_WINDOW
    )

  return process.pid



