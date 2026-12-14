### Pull publication info from Erik's Google Scholar to make pages ###
#### NEEDS TO BE REBUILT TO ACCOUNT FOR SCHOLAR PACKAGE BEING BLOCKED BY CAPTCHA ### 

### Alternatives: 


## Occassionally, there will be some strangeness from google scholar, so just check the pages. E.g. scrambled initials and order for one pub. Fixed it manually in Yaml.
library(tidyverse)
library(stringr)
library(openalexR)

## Pull data
authors <- oa_query(
        entity = "authors",
        search = "Erik Emilson"
) |>
        oa_request()

author_id <- sub("https://openalex.org/", "", authors[[1]]$id)

works <- oa_fetch(
        entity = "works",
        author.id = author_id
)

works <- works |> filter(publication_year >= 2021)

#### Stopped here

## Apply additional custom filtering to just most recent
## Find the titles that are already in the dataset and filter out
db.pubs <- list.files("content/publication", pattern = "index.md", full.names = T, recursive = T)

db.pubs <- db.pubs[!grepl("_index", db.pubs)]

db.pub.titles <- sapply(db.pubs, function(x){
        temp <- readLines(x)
        title <- grep("title:", temp, value = T)
        title <- gsub("'|title: ", "", title)
        return(title)
}) %>% unlist()

Erik_pubs <- works[!tolower(str_trim(works$title)) %in% tolower(str_trim(db.pub.titles)) & works$type == "article", ]
rm(db.pub.titles)


for(pub in 1:nrow(Erik_pubs)){
        curr_pub<- Erik_pubs[pub, ]
        
        pubhtml_linkto <- 
        pubhtml_linktopdf <- curr_pub$pdf_url
        pubhtml_linktofull <- curr_pub$landing_page_url
        
        pubabstract <- curr_pub$abstract
        
        first_auth <- curr_pub$authorships[[1]]$display_name[1]
        
        pubauths <- curr_pub$authorships[[1]]$display_name
        
        pubauths <- str_replace_all(
                pubauths,
                c("Szkokan-" = "")
        ) #Replace any known name changes
        
        ## compare listed authors to team names
        auth_profiles <- list.dirs("content/authors", recursive = FALSE, full.names = FALSE)
        
        pub_auths_repl<- sapply(pubauths, function(x){
                authsrch <- paste(str_extract(x, "^."), 
                                  gsub(".* ", "", str_extract(x, " .+$")), 
                                  sep="_")
                if(sum(authsrch == auth_profiles) > 0){auth_profiles[authsrch == auth_profiles]
                }else{x}
                
        })
        
        pubauths <- str_c(paste("\n- ", pub_auths_repl), collapse ="")
        
        pubdate <- curr_pub$publication_date
        
        pubdate <- as.Date(str_c(pubdate, collapse = "-"))
        pubdate <- paste(pubdate, "T00:00:00Z", sep="")
        
        curr_date <- paste(Sys.Date(), "T00:00:00Z", sep="")
        ## write out to the page headers##
        
        YMl_head <- paste("--- ",
                          "\nabstract: ",'"', pubabstract, '"', 
                          "\nauthors: ", pubauths, 
                          "\nfeatured: false", 
                          "\nprojects: []",
                          "\npublication: ", paste("'*", curr_pub$source_display_name, "*'", sep=""),
                          "\npublication_short: ''",
                          '\npublication_types:\n- "2"', 
                          "\ndate: '", pubdate, "'",
                          "\npublishDate: '", Sys.Date(), "'",
                          "\ntitle: '", curr_pub$title, "'",
                          "\nurl_pdf: ", '"', pubhtml_linktopdf, '"',  
                          "\nurl_source: ", '"',pubhtml_linktofull,'"',
                          "\n--- \n\n",
                          sep="")
        
        fold_name <- paste(str_extract(first_auth, "[[:alpha:]]+$"), year(curr_pub$publication_date), str_extract(curr_pub$id, "[[:alnum:]]+$"), sep="_")
        if(!dir.exists(paste("content/publication", fold_name, sep="/"))){dir.create(paste("content/publication", fold_name, sep="/"))}
        
        stringi::stri_write_lines(YMl_head, paste("content/publication", fold_name, "index.md", sep="/"))
}


