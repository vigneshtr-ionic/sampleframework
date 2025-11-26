Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.news");

SkilltronUI.view.corporate.news.NewsPostItems = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        postData: React.PropTypes.object.isRequired,
        onNewsPostClick:  React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onNewsPostClick: Utils.emptyFn
        }
    },

    render: function () {
        return (
            <div className={"news-post-container "} onClick={this.props.onNewsPostClick.bind(null,this.props.postData.postUrl)}>
                <div className={"post-image-wraper show-loading-placeholder"}>
                    <SkilltronUI.util.SlickImage imageUrl={this.props.postData.thumbnailUrl} />
                </div>
                <div className ="post-content-wraper">
                    <div className="post-title">
                        {this.props.postData.title}
                    </div>
                    <div className="post-source-info show-loading-placeholder">
                        <span className="sorce-name">{this.props.postData.source} - {Skilltron.model.news.NewsPost.fromNow(this.props.postData.publishedDate)}</span>
                    </div>
                </div>
            </div>
        );
    }
});