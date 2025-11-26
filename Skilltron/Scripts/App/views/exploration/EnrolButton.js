Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.EnrolButton = React.createClass({
    propTypes: {
        onEnrol: React.PropTypes.func,
        onLearnNow: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onEnrol: Utils.emptyFn,
            onLearnNow: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            status: 1 // 1 - Enrol, 2 - Enrolling, 3 - Learn Now
        }
    },

    render: function () {
        var btnLabel = "", clickHandler = Utils.emptyFn;
        switch (this.state.status) {
            case 1:
                btnLabel = "Enrol";
                clickHandler = this.onEnrol;
                break;
            case 2:
                btnLabel = "Enrolling..";
                break;
            case 3:
                btnLabel = "Learn Now";
                clickHandler = this.props.onLearnNow;
                break;
        }

        return <AppButton buttonLabel={btnLabel} buttonCls="enroll-button" clickHandler={clickHandler}/>;
    },

    onEnrol: function () {
        this.setState({
            status: 2
        }, function () {
            this.props.onEnrol(this.complete);
        });
    },

    complete: function () {
        this.setState({
            status: 3
        })
    },

});
