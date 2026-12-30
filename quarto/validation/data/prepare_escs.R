##########################################################################################
# PREPARE df_escs.rda FROM THE EUGENE-SPRINGFIELD COMMUNITY SAMPLE
##########################################################################################
# Source: Goldberg (2018), Harvard Dataverse, CC0 1.0. Three files:
#   IPIP2539.sav        https://doi.org/10.7910/DVN/UF52WY  1,142 people, 2,539 IPIP items
#   PPQ.sav             https://doi.org/10.7910/DVN/BTNABX  the VIA items as given in 2004
#   demographics-1.sav  https://doi.org/10.7910/DVN/VGMXJX  sex and age
# Dataverse refuses most downloads from scripts, so download the files in a browser first.
#
# data/escs_key.csv has the scoring key of 22 IPIP inventories: the scale of each item, its
# column in df_escs (code) and its direction (key: 1 or -1), as in the scoring keys at
# https://ipip.ori.org/newMultipleconstructs.htm. Four items of those keys are not in the
# data. Two are scored with an item that says the opposite (substitute = TRUE): Enjoy the
# beauty of nature and Rarely put people under pressure. The other two are left out: Am not
# a very enthusiastic person and Do not have an assertive personality.
# data/escs_scales.csv has one row per scale: its label, the group of scales it belongs to,
# the original scale it stands for and the values published at ipip.ori.org, copied on
# 30 December 2026 (alpha of both scales and their correlation).
#
# The pages load the result (data/df_escs.rda); this script has to run again only to change
# the items. From quarto/validation/:
#   Rscript data/prepare_escs.R path/to/folder   # the folder with the three files
##########################################################################################
args <- commandArgs(trailingOnly = TRUE)
files <- c(ipip = "IPIP2539.sav", ppq = "PPQ.sav", demographics = "demographics-1.sav")
if (length(args) != 1 || !all(file.exists(file.path(args[1], files)))) {
  stop("Give the folder with ", paste(files, collapse = ", "))
}
sav <- lapply(files, function(file) {
  data <- as.data.frame(haven::zap_labels(haven::read_sav(file.path(args[1], file))))
  names(data) <- tolower(names(data))
  return(data)
})
ipip <- sav$ipip
ppq <- sav$ppq
key <- read.csv("data/escs_key.csv", stringsAsFactors = FALSE)
##########################################################################################
# VIA ITEMS: IPIP2539 has the middle answer in place of some skipped answers, and PPQ has
# the answers as given. PPQ gives 34 people other ids than the rest of the data: each of
# them has exactly the answers of one person in IPIP2539
##########################################################################################
shared <- setdiff(intersect(names(ppq), names(ipip)), "id")
main <- as.matrix(ipip[, shared])
for (i in which(!ppq$id %in% ipip$id)) {
  answers <- as.numeric(ppq[i, shared])
  same <- colSums(t(main) == answers, na.rm = TRUE)
  stopifnot(max(same) == sum(!is.na(answers)))
  ppq$id[i] <- ipip$id[which.max(same)]
}
stopifnot(!anyDuplicated(ppq$id))
via <- unique(key$code[key$inventory == "via"])
ipip[, via] <- ppq[match(ipip$id, ppq$id), via]
##########################################################################################
# SAVE: the keyed items (1-5, not reversed), sex and age of everyone who answered an item
##########################################################################################
codes <- unique(key$code)
people <- sav$demographics[match(ipip$id, sav$demographics$id), ]
df_escs <- data.frame(
  id = as.integer(ipip$id),
  sex = factor(people$sex, levels = c("M", "F"), labels = c("Men", "Women")),
  age = as.integer(people$age)
)
df_escs[codes] <- lapply(ipip[codes], as.integer)
df_escs <- df_escs[rowSums(!is.na(df_escs[codes])) > 0, ]
rownames(df_escs) <- NULL
stopifnot(all(unlist(df_escs[codes]) %in% c(1:5, NA)))
cat(nrow(df_escs), "people,", length(codes), "items\n")
print(table(df_escs$sex, useNA = "ifany"))

save(df_escs, file = "data/df_escs.rda", compress = "xz")
