library(ellmer)
library(tidyverse)

image_files <- list.files("images", full.names = TRUE)
image_files

client <- chat_anthropic()
client$set_system_prompt(
  "You are a terse assistant tasked with interpreting environmental imagery, remote sensing, and forestry. When provided with an image, provide an integer between 0 and 100, inclusive, representing the percent of the image that is forested."
)

out <- list()
for (file in image_files) {
  # THIS IS VERY IMPORTANT
  # Clone the client before passing an image so that context
  # doesn't accumulate, otherwise you're paying for the tokens
  # both for the image and the images preceding.
  client_ <- client$clone()
  res <- client_$chat_structured(
    content_image_file(file),
    type = type_object(
      percentage = type_integer("Percentage of the image that is forested.")
    )
  )

  out[[file]] <- list(percentage = res$percentage, cost = client_$get_cost())
}

out

#> > client_$get_tokens()
#> # A tibble: 1 × 5
#>   input output cached_input cost       input_preview
#>   <dbl>  <dbl>        <dbl> <ellmr_dl> <chr>        
#> 1 1377.     37            0 $0.00      ImageInline 
#>
#> 1377 * (3 / 1000000)
#> [1] 0.004131


# ---------------------------------------------------------
# If we want the model to "think out loud" before it 
# generates a response...
client <- chat_anthropic()
client$set_system_prompt(
  "You are a terse assistant tasked with interpreting environmental imagery, remote sensing, and forestry. When provided with an image, provide an integer between 0 and 100, inclusive, representing the percent of the image that is forested."
)

out <- list()
for (file in image_files) {
  # THIS IS VERY IMPORTANT
  # Clone the client before passing an image so that context
  # doesn't accumulate, otherwise you're paying for the tokens
  # both for the image and the images preceding.
  client_ <- client$clone()
  client_$chat(
    content_image_file(file), 
    "In three sentences, reflect on the percentage of this image that is forested."
  )
  res <- client_$chat_structured(
    "Provide your final estimate.",
    type = type_object(
      percentage = type_integer("Percentage of the image that is forested.")
    )
  )

  out[[file]] <- list(percentage = res$percentage, cost = client_$get_cost())
}


#> > client_$get_tokens()
#> # A tibble: 2 × 5
#>   input output cached_input cost       input_preview                              
#>   <dbl>  <dbl>        <dbl> <ellmr_dl> <chr>                                      
#> 1   420    101            0 $0.00      ImageInline, Text[In three sentences, refl…
#> 2  1536     37            0 $0.01      Text[Provide your final estimate.]  
#>
#> > as.numeric(sum(client_$get_tokens()$cost))
#> [1] 0.007938

out

# -------------------------------------------------------------
# Finally, could we speed this up a bit? Note that, when you first
# sign up for an API key, you'll be rate-limited relatively heavily,
# so the speedups might not be huge.
client <- chat_anthropic()
client$set_system_prompt(
  "You are a terse assistant tasked with interpreting environmental imagery, remote sensing, and forestry. When provided with an image, provide an integer between 0 and 100, inclusive, representing the percent of the image that is forested."
)

assemble_user_prompt <- function(path) {
  list(
      content_image_file(path), 
      "In three sentences, reflect on the percentage of this image that is forested."
  )
}

batch_chat(
  client, 
  lapply(image_files, assemble_user_prompt),
  path = "batch/store.json",
  wait = FALSE
)

# ...and then do the `batch_chat_structured`, but i don't
# know if there's an entry point to providing many clients.
