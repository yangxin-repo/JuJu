import sys
import time

from playwright.sync_api import sync_playwright

Save_Counts = 0

def monitor_save_data(page, 
                      filename:str):

    modal = (page.locator(".modal-dialog")
             .filter(has=page.locator("#save_type")))

    global Save_Counts
    while True:

        try:
            print("waiting for saving")
            modal.wait_for(state="visible",
                           timeout=1000)
        except Exception as e:

            if page.isclosed():
                print("page is closed")
                return None
            else:
                time.sleep(1)
                continue

        selectize_input = modal.locator("#save_type-selectized")
                                                                                                                                     
        selectize_input.click()

        rds_option = page.locator(
            ".selectize-dropdown:visible .option[data-value='rds']"
        )

        rds_option.wait_for(state="visible",
                            timeout=0)

        rds_option.click()

        Save_Counts += 1
        modal.locator("#save_filename").fill(f"{filename}_{Save_Counts}")

        modal.locator("#save_data_execute").click()

        modal.wait_for(state="hidden",
                       timeout=0)

def main(port:int,
         shiny_url:str,
         filename:str) -> None:

    with sync_playwright() as p:
        
        browser = p.chromium.connect_over_cdp(f"http://127.0.0.1:{port}")
        context = browser.contexts[0]

        while True:

            print("waiting for shiny page")
            page = next(
                (pg for pg in context.pages if pg.url.startswith(shiny_url)),
                None
            )
            if page is not None:
                try:
                 monitor_save_data(page = page,
                                   filename = filename)
                except Exception as e:
                    print("monitor is wrong")
                    time.sleep(1)
                    continue
            else:
                time.sleep(1)
                continue

if __name__ == "__main__":

    port = int(sys.argv[1])
    shiny_url = sys.argv[2]
    filename = sys.argv[3]

    main(
        port=port,
        shiny_url=shiny_url,
        filename=filename
    )