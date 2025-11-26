Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.news");

SkilltronUI.view.corporate.news.NewsBucketItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        bucketData: React.PropTypes.object.isRequired,
        onMainNewsItemClick:  React.PropTypes.func,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onMainNewsItemClick: Utils.emptyFn,
            ctrCls: ""
        }
    },

    render: function () {
        var subPosts = [];

        var relevantPost = this.props.bucketData.articles[0];
        var subPostItems = this.props.bucketData.articles.slice(1,3); // Get 2 more items after the first
        var subPosts = subPostItems.map(function (article){
            return (<SkilltronUI.view.corporate.news.NewsPostItems key = {article.postId}
                                                                   postData = {article}
                                                                   user = {this.props.user}
                                                                   onNewsPostClick = {this.props.onMainNewsItemClick}/>);
        }, this);

        return (
            <div className="news-bucket-container ">
                <div className="popular-post-container " onClick={this.props.onMainNewsItemClick.bind(null,relevantPost.postUrl)}>
                    <SkilltronUI.util.SlickImage imageUrl={relevantPost.thumbnailUrl} ctrCls={"image-ctr"} />
                    <div className="bottom-layer"></div>
                        <div className="bottom-left show-loading-placeholder">
                            <div className="genre"> <span className="genre-name">{this.props.bucketData.feedCategoryName}</span> </div>
                            <div className="title-ctr">{relevantPost.title}</div>
                            <div className="source-ctr">{relevantPost.source} - {Skilltron.model.news.NewsPost.fromNow(relevantPost.publishedDate)}</div>
                        </div>
                </div>
                {subPosts}
                <div className={"more-container"} onClick={this.onMoreButtonClick}>
                    <div className={"more-button"}>More</div>
                </div>
            </div>
        )
    },

    onMoreButtonClick : function () {
        window.open(this.props.bucketData.moreUrl,"_blank");
    }
})