Utils.namespace("Skilltron.model.news");

Skilltron.model.news.NewsPost = (function () {
    var NewsPostClass = function (postData) {
        this.postId = postData.postId || S.generateRandomNumber(5, true);
        this.title = postData.title || "";
        this.publishedDate = postData.timestamp || null;
        this.source = postData.source || "";
        this.postUrl = postData.postUrl || "";
        this.thumbnailUrl = postData.thumbnailUrl || "https://pvibe.in/mmlogo.jpg";
        this.simpleDescription = postData.simpleDescription || "";
    }

    //// STATIC METHODS

    NewsPostClass.getLoadingStateMockData = function () {
        var newsPostItems = [];
        for (var i = 0; i < 4 ; i++) {
            newsPostItems.push(new NewsPostClass({
                "postId" : S.generateRandomNumber(5, true),
            }));
        }
        return newsPostItems;
    }

    NewsPostClass.fromNow = function(input) {
        if (!input || !input.length || input == "")
            return input;

        var startDate = new Date(moment.utc(input));
        var presentDate = new Date(moment.utc());
        if (startDate > presentDate) {
            return 'now';
        }
        var hours = moment(presentDate).diff(startDate, 'hours');
        var startDay = '', presentDay = '';
        startDay = moment(startDate).day();
        presentDay = moment(presentDate).day();
        if (parseInt(hours) > 15 && parseInt(hours) < 24 && (startDay == presentDay)) {
            return 'today';
        } else {
            var string = moment(new Date(moment.utc(input))).fromNow();
            if (string.indexOf('hours ago', 'an hour ago', 'minutes ago', 'a minute ago', 'days ago', 'a day ago', 'months ago', 'a month ago', 'a few seconds ago')) {
                string = string.replace('a few seconds ago', 'sec ago');
                string = string.replace('hours ago', 'hrs ago');
                string = string.replace('an hour ago', '1 hr ago');

                string = string.replace('minutes ago', 'mins ago');
                string = string.replace('a minute ago', '1 min ago');

                string = string.replace('days ago', 'days ago');
                string = string.replace('a day ago', '1 day ago');

                string = string.replace('months ago', 'mons ago');
                string = string.replace('a month ago', '1 mon ago');
                return string;
            }
        }
    }

    return NewsPostClass;
})();