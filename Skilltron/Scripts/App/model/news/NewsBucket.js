Utils.namespace("Skilltron.model.news");

Skilltron.model.news.NewsBucket = (function () {
    var NewsBucketClass = function (bucketData) {
        bucketData = bucketData || {};
        this.bucketNum = bucketData.feedCategoryId || S.generateRandomNumber(5, true);
        this.feedCategoryName = bucketData.feedCategoryName || "";
        this.moreUrl = bucketData.moreUrl || "#";
        this.articles = this.getPostItems(bucketData.articles);
    };

    Utils.extend(NewsBucketClass.prototype, {
        getPostItems : function(posts) {
            var newsPostItems = [];
                posts.forEach(function(item){
                    newsPostItems.push(new Skilltron.model.news.NewsPost(item));
                });
            return newsPostItems;
        }
    });

    //// STATIC METHODS
    NewsBucketClass.getLoadingStateMockData = function () {
        var newsBucketItems = [];
        for (var i = 0; i < 3; i++) {
            newsBucketItems.push(new NewsBucketClass({
                "bucketNum": S.generateRandomNumber(5, true),
                articles: Skilltron.model.news.NewsPost.getLoadingStateMockData()
            }));
        }
        return newsBucketItems;
    }
    return NewsBucketClass;
})();