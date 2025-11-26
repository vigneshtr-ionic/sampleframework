/**
 * Created by ragu on 20-10-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostItemDetailDisplay = React.createClass({
    propTypes: {
        buzzItem: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
        }
    },

    getInitialState: function () {
        return {
        };
    },

    componentDidMount: function () {
    },

    render: function () {
        var recentViewers = [], andSoOn = "";
        var recentViewersData = this.props.buzzItem.recentViewers;
        if (recentViewersData.length > 0) {
            for (var i = 0; (i < 3 && i < recentViewersData.length); i++) {
                recentViewers.push(
                    <div className="round-thumbnail" key={i}
                         style={{ backgroundImage: "url({0})".format(recentViewersData[i].viewedUserImage) }}></div>);
            }
            if (recentViewersData.length > 3) {
                andSoOn = <AppButton buttonCls="recent-view-expand" buttonLabel="..."/>;
            }
        }

        var responseSummary = "",
            createdOn = (
                <div className="posted-date">
                    {moment.utc(this.props.buzzItem.createdOn).local().format("hh:mm a, MMM DD")}
                </div>);
        if (this.props.buzzItem.viewCount > 0) {
            var viewsText = (this.props.buzzItem.viewCount === 1) ? "View" : "Views";
            responseSummary = (
                <div className="footer-container">
                    <div className="view-count-text">
                        <span className="view-count">{this.props.buzzItem.viewCount}</span>
                        <span>{viewsText}</span>
                    </div>
                    <div className="recent-viewed-user-pics">
                        {recentViewers}
                        {andSoOn}
                    </div>
                    <div className="response-highlights">
                        <div className="response-text">Responses</div>
                        <div className="response-buttons">
                            <AppButton buttonCls="text-comment"
                                       buttonLabel={this.props.buzzItem.textReplyCount.toString()}
                                       buttonIconCls="icon-text-reply"/>
                            <AppButton buttonCls="video-comment"
                                       buttonLabel={this.props.buzzItem.videoReplyCount.toString()}
                                       buttonIconCls="icon-video-reply"/>
                        </div>
                    </div>
                </div>);
        }

        return (
            <li className="col-sm-12 buzz-item-container">
                <div className="posted-by-contain">
                    <div className="round-thumbnail large-thumbnail"
                         style={{ backgroundImage: "url({0})".format(this.props.buzzItem.authorProfileImage) }}>
                    </div>
                    <div className="posted-by-detail">
                        <span className="posted-name">{this.props.buzzItem.authorName}</span>
                    </div>
                </div>
                <div className="buzz-post-info">
                    {createdOn}
                    <div className="col-xs-12 feed-text">
                        {String.lineBreakToNewline(this.props.buzzItem.buzzPostContent)}
                    </div>
                    {this.checkAndShowAttachments()}
                </div>
                {responseSummary}
                <div className="shared-with text-capitalize">
                    Shared with colleagues enrolled in <i>"Sustainable mobility"</i>
                </div>
            </li>);
    },

    checkAndShowAttachments: function () {
        var attachmentsDisplay = "";
        if (this.props.buzzItem.attachments.length > 0) {
            var attachmentItems = [];
            this.props.buzzItem.attachments.forEach(function (attachment) {
                attachmentItems.push(
                    <SkilltronUI.view.buzz.BuzzPostAttachmentDisplay key={attachment.attachmentId}
                                                                     notSelectable={true}
                                                                     notDeletable={true}
                                                                     buzzPostAttachment={attachment}/>);
            });

            attachmentsDisplay =
                <ul className="buzz-attachments-list">
                    {attachmentItems}
                </ul>;
        }

        return attachmentsDisplay;
    }
});
