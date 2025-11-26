Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TopicPlanItemEditView = React.createClass({
    propTypes: {
        onOkay: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        topicItemName:React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onOkay: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            topicItemName:""
        };
    },

    getInitialState: function () {
        return {
            newTopicItemName: this.props.topicItemName
        };
    },

    render: function () {
        return (
            <div className="topic-description">
                <SkilltronUI.util.ExpandingTextArea placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.topicPlanItem.editView.topicPlaceholder")}
                                                    onChange={this.textChange}
                                                    value={this.state.newTopicItemName}
                                                    focused={true}/>
                <AppButton buttonIconCls="icon-correct" clickHandler={this.triggerOkay}/>
                <AppButton buttonIconCls="icon-wrong" clickHandler={this.triggerCancellation}/>
            </div>
        );
    },

    textChange: function (textChange) {
        this.setState({newTopicItemName: textChange});
    },

    triggerOkay: function (e) {
        e.stopPropagation();
        if (this.state.newTopicItemName === this.props.topicItemName) {
            this.props.onCancel();
        }else{
            this.props.onOkay(this.state.newTopicItemName);
        }
    },

    triggerCancellation: function (e) {
        e.stopPropagation();
        this.props.onCancel();
    }

});
