/**
 * Created by ragu on 28-09-2016.
 */
Utils.namespace("Skilltron.model");

Skilltron.model.BuzzPostItem = (function () {
    var BuzzPostItemClass = function (buzzItemData) {
        buzzItemData = buzzItemData || {};

        this.buzzPostId = buzzItemData.buzzPostId || 0;
        this.status = buzzItemData.status || BuzzPostItemClass.BuzzPostStatus.DRAFT;
        this.createdBy = buzzItemData.createdBy || '';
        this.authorName = buzzItemData.authorName || '';
        this.buzzPostType = buzzItemData.buzzPostType || 1; // 1 is the default buzz post type. Some clients may have additional types.
        this.authorProfileImage = buzzItemData.authorProfileImage || '';
        this.isUnRead = buzzItemData.isUnRead || false;
        this.contextImage = buzzItemData.contextImage || '';
        this.buzzPostContent = buzzItemData.buzzPostContent || '';
        this.buzzPostShareType = buzzItemData.buzzPostShareType || BuzzPostItemClass.ShareTypes.EVERYONE;
        this.buzzPostContextType = buzzItemData.buzzPostContextType || 0;
        this.buzzPostContextId = buzzItemData.buzzPostContextId || 0;
        this.contextName = buzzItemData.contextName || '';
        this.batchId = buzzItemData.batchId || 0;
        this.batchName = buzzItemData.batchName || '';
        this.buzzPostMetaData = buzzItemData.buzzPostMetaData || "";

        this.viewCount = buzzItemData.viewCount || 0;
        this.audioReplyCount = buzzItemData.audioReplyCount || 0;
        this.videoReplyCount = buzzItemData.videoReplyCount || 0;
        this.textReplyCount = buzzItemData.textReplyCount || 0;
        this.totalReplyCount = buzzItemData.totalReplyCount || 0;
        this.createdOn = buzzItemData.createdOn || null;
        this.updatedOn = buzzItemData.updatedOn || null;
        this.audiences = buzzItemData.audiences || [];
        this.audiencesDetail = buzzItemData.audiencesDetail || [];
        this.attachments = _initAttachments((buzzItemData.attachments || []), buzzItemData.convertedPageInfos);
        this.recentViewers = buzzItemData.recentViewers || [];
        this.commentedText = buzzItemData.commentedText ? JSON.parse(buzzItemData.commentedText) : null;
        this.isNewPost = false;
        this.copyInMail= buzzItemData.copyInMail || false;

        // For blog
        this.authorMetaData = buzzItemData.authorMetaData || {};
    };


    var _initAttachments = function (attachmentsConfig, convertedPages) {
        return attachmentsConfig.map(function (attachmentConfig) {
            var attchment = new Skilltron.model.BuzzPostItemAttachment(attachmentConfig);
            if (attchment.isPreviewable() && ((Skilltron.model.FileProcessing.SupportedImageExtensions.contains(attchment.fileExtension.toLowerCase())) || (Skilltron.model.FileProcessing.SupportedVideoFileExtensions.contains(attchment.fileExtension.toLowerCase()))) && convertedPages) {
                attchment.setConvertedPagesInfo([convertedPages[0]]);
            }
            return attchment;
        })
    };

    Utils.extend(BuzzPostItemClass.prototype, {

        isDraft: function () {
            return this.status === BuzzPostItemClass.BuzzPostStatus.DRAFT;
        },

        getThumbnailUrl: function () {
            var thumbnailUrl = this.authorProfileImage;
            if (thumbnailUrl) {
                var filePathInParts = this.authorProfileImage.split(".");
                filePathInParts[filePathInParts.length - 2] += "_th";
                thumbnailUrl = filePathInParts.join(".");
            }
            return thumbnailUrl;
        },

        setCreatedOn: function (date) {
            this.createdOn = date;
        },

        setNew: function (newStatus) {
            this.isNewPost = newStatus;
        },

        isNew: function () {
            return this.isNewPost;
        },

        getTotalResponsesCount: function () {
            return this.totalReplyCount;
        },

        getMediaResponsesCount: function () {
            return this.videoReplyCount + this.audioReplyCount;
        },

        isClassRoomBatchLevelBuzzPost(){
            return Boolean(this.buzzPostMetaData) && JSON.parse(this.buzzPostMetaData).batchId !== undefined;
        }

    });

    //// ENUMs

    BuzzPostItemClass.BuzzPostStatus = {
        DRAFT: 1,
        PUBLISHED: 2
    };

    BuzzPostItemClass.ShareTypes = {
        EVERYONE: 1,
        SPECIFIC_AUDIENCE: 2,
        SPECIFIC_CONTEXT: 3,
        SPECIFIC_TEAM: 4,
        ALL: 5,
        SPECIFIC: 6,
        SPECIFIC_MODULE: 7
    };

    BuzzPostItemClass.BuzzPostContextTypes = {
        SKILL: 1,
        COURSE: 2,
        BATCH: 3,
        TEAM: 4
    };

    BuzzPostItemClass.BuzzPostActionContextTypes = {
      ARTIFACT: 1,
      MODULE: 2
    };

    BuzzPostItemClass.BuzzErrorTypes =
        {
            NOT_AVAILABLE: 1,
            NOT_ACCESSIBLE: 2
        };

    BuzzPostItemClass.getBuzzPostFilterTabs = function(){
        return [{
            id:1,
            key1:"skillId",
            key2:"skillName",
            key3:"skills",
            cls:"skill-list",
            sharetype:Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER,
            name: S.getLocaleText("buzzView.skillFilterText")
        },{
            id:2,
            key1:"teamId",
            key2:"teamName",
            key3:"teams",
            cls:"teams-list",
            sharetype:Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM,
            name: S.getLocaleText("buzzView.teamFilterText")
        },{
            id:3,
            key1:"filterValueId",
            key2:"filterName",
            key3:"dateFilters",
            cls:"date-filters",
            sharetype:100,
            name: S.getLocaleText("buzzView.dateFilterText")
        },{
                id:4,
                key1:"filterValueId",
                key2:"filterName",
                key3:"relevanceFilters",
                cls:"relevance-filters",
                sharetype:101,
                name: S.getLocaleText("buzzView.relevanceFilter")
        }];
    }

    BuzzPostItemClass.getSortOptionsForBuzz = function (selectedSortType) {
            return [
                {
                    value: 1,
                    label: S.getLocaleText("buzzView.sortOptions.buzzStatus")
                },
                {
                    value: selectedSortType === 3 ? 2 : 3,
                    label: selectedSortType === 3 ? S.getLocaleText("buzzView.sortOptions.recentlyUpdatedFromLast") : S.getLocaleText("buzzView.sortOptions.recentlyUpdated")
                },
                {
                    value: selectedSortType === 5 ? 4 : 5,
                    label: selectedSortType === 5 ? S.getLocaleText("buzzView.sortOptions.recentlyPostedFromLast") : S.getLocaleText("buzzView.sortOptions.recentlyPosted")
                },
                {
                    value: selectedSortType === 7 ? 6 : 7,
                    label: selectedSortType === 7 ? S.getLocaleText("buzzView.sortOptions.mostViewedFromLast") : S.getLocaleText("buzzView.sortOptions.mostViewed")
                },
                {
                    value: selectedSortType === 9 ? 8 : 9,
                    label: selectedSortType === 9 ? S.getLocaleText("buzzView.sortOptions.mostCommentedFromLast") : S.getLocaleText("buzzView.sortOptions.mostCommented")
                }
            ];
    };

    BuzzPostItemClass.getSortOptionsForDashboard = function () {
        var sortOptions = [
            {
                label:S.getLocaleText("buzzView.sortOptions.buzzStatus"),
                id: "status",
            },
            {
                label:S.getLocaleText("buzzView.sortOptions.recentlyUpdated"),
                id: "recentlyUpdated",
                asc: {
                    label: S.getLocaleText("buzzView.sortOptions.recentlyUpdated"),
                    id: "recentlyUpdatedAsc"
                },
                desc: {
                    label: S.getLocaleText("buzzView.sortOptions.recentlyUpdatedFromLast"),
                    id: "recentlyUpdatedDesc"
                }
            },
            {
                label:S.getLocaleText("buzzView.sortOptions.recentlyPosted"),
                id: "recentlyPosted",
                asc: {
                    label: S.getLocaleText("buzzView.sortOptions.recentlyPosted"),
                    id: "recentlyPostedAsc"
                },
                desc: {
                    label: S.getLocaleText("buzzView.sortOptions.recentlyPostedFromLast"),
                    id: "recentlyPostedDesc"
                }
            },
            {
                label:S.getLocaleText("buzzView.sortOptions.mostViewed"),
                id: "mostViewed",
                asc: {
                    label:S.getLocaleText("buzzView.sortOptions.mostViewed"),
                    id: "mostViewedAsc"
                },
                desc: {
                    label:S.getLocaleText("buzzView.sortOptions.mostViewedFromLast"),
                    id: "mostViewedDesc"
                }
            },
            {
                label:S.getLocaleText("buzzView.sortOptions.mostCommented"),
                id: "mostCommented",
                asc: {
                    label:S.getLocaleText("buzzView.sortOptions.mostCommented"),
                    id: "mostCommentedAsc"
                },
                desc: {
                    label:S.getLocaleText("buzzView.sortOptions.mostCommentedFromLast"),
                    id: "mostCommentedDesc"
                }
            }
        ]
        return sortOptions;
    };

    BuzzPostItemClass.RelevanceFilters = {
        POSTED_BY_ME: 1,
        POSTED_BY_OTHERS: 2,
        COMMENTED_BY_ME: 3
    };

    BuzzPostItemClass.getRelevanceFilterLabel = function (type) {
        var filterLabel = "";
        switch (type)
        {
            case BuzzPostItemClass.RelevanceFilters.POSTED_BY_ME:
                filterLabel = S.getLocaleText("buzzView.filterOptions.postedbyme");
                break;
            case BuzzPostItemClass.RelevanceFilters.POSTED_BY_OTHERS:
                filterLabel = S.getLocaleText("buzzView.filterOptions.postedbyothers");
                break;
            case BuzzPostItemClass.RelevanceFilters.COMMENTED_BY_ME:
                filterLabel = S.getLocaleText("buzzView.filterOptions.commentedbyme");
                break;
        }
        return filterLabel;
    };

    BuzzPostItemClass.BuzzPostType = {
        BUZZ_POST: 1
    }


    return BuzzPostItemClass;
})();

module.exports = Skilltron.model.BuzzPostItem;
