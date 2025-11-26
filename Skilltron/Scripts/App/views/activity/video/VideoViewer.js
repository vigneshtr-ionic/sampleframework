Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.video")

SkilltronUI.view.video.VideoViewer = React.createClass({
    propTypes: {
        videoActivity: React.PropTypes.object.isRequired,
        onReUpload: React.PropTypes.func,
        canEdit: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            canEdit: false,
            onReUpload: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            videoMetaDataLoaded: false,
            videoMetaDataLoadedCallback: Utils.emptyFn,
            videoDuration: null,
        };
    },

    componentDidMount: function () {
        var videoElement = ReactDOM.findDOMNode(this.refs.videoElement);
        videoElement.addEventListener('loadedmetadata', this.setVideoDuration);
    },

    componentWillUnmount: function () {
        var videoElement = ReactDOM.findDOMNode(this.refs.videoElement);
        videoElement.removeEventListener('loadedmetadata', this.setVideoDuration);
    },

    render: function () {
        var extraCls = this.props.canEdit ? "include-embed-buttons" : "";
        var buttonContainer = "";
        if (this.props.canEdit) {
            buttonContainer = (
                <div className="text-center buttons-ctr">
                    <AppButton buttonLabel="Re-upload" buttonIconCls="icon-reupload"
                               clickHandler={this.props.onReUpload} key={4} />
                </div>);
        }

        var videosInfo = this.props.videoActivity.convertedPagesInfo, sources = [];
        videosInfo.forEach(function (videoInfo, i) {
            var fileSrc = videoInfo.pageUrl,
                fileType = fileSrc.split(".").pop().toLowerCase();
            sources.push(<source key={i} src={fileSrc} type={"video/{0}".format(fileType)}></source>);
        }, this);

        return (
            <div className={"col-xs-12 v-span-viewport-below-top-bar document-activity-viewer " + extraCls}>
                <video className="video-activity-element" controls preload="metadata" ref="videoElement">
                    {sources}
                </video>
                {buttonContainer}
            </div>
        );
    },

    setVideoDuration: function (e) {
        var videoElement = e.currentTarget, me = this;
        this.state.videoMetaDataLoadedCallback({
            duration: videoElement.duration
        });
        this.setState({
            videoMetaDataLoaded: true,
            videoDuration: videoElement.duration,
            videoMetaDataLoadedCallback: Utils.emptyFn // Set this to empty, since this has been called once now
        });
    },

    getVideoDuration: function (callback) {
        if (this.state.videoMetaDataLoaded) {
            callback(this.state.videoDuration);
        } else {
            // Set the callback on the state, so that it can get called.
            this.setState({
                videoMetaDataLoadedCallback: callback
            });
        }
    }
});
