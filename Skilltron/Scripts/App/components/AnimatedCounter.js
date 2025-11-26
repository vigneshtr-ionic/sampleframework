window.AnimatedCounter = React.createClass({
    propTypes: {
        duration: React.PropTypes.number.isRequired,
        ctrCls: React.PropTypes.string.isRequired,
        number: React.PropTypes.number.isRequired,
        id: React.PropTypes.string.isRequired,
        formatNumbers: React.PropTypes.bool.isRequired,
        stringFormat: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            duration: 2500,
            number: 100,
            ctrCls: "",
            id: 'counter',
            formatNumbers: false,
            stringFormat: null
        };
    },

    componentDidMount: function(){
      var me = this;
      var el = ReactDOM.findDOMNode(this.refs["animatedCounter{0}".format(this.props.id)]);
      $(el).each(function () {
          $(this).prop('Counter',0).animate({
              Counter: $(this).text()
          }, {
              duration: me.props.duration,
              easing: 'swing',
              step: function (now) {
                  $(this).text(
                    (me.props.stringFormat !== null
                      ? me.props.stringFormat
                      : "{0}")
                      .format(me.props.formatNumbers
                                ? Math.ceil(now).toLocaleString()
                                : Math.ceil(now))
                    );
                }
          });
        });
    },

    render: function () {
        return (<span ref={"animatedCounter{0}".format(this.props.id)} className={"animated-counter {0}".format(this.props.ctrCls)}>{this.props.number}</span>);
    }
});
