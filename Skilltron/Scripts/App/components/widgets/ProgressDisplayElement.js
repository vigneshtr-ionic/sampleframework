Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ProgressDisplayElement = React.createClass({
    propTypes: {
      value: React.PropTypes.number,
      identifier: React.PropTypes.string,
      strokeWidth: React.PropTypes.number,
      trailWidth: React.PropTypes.number,
      height: React.PropTypes.number,
      width: React.PropTypes.number,
      progressElementType: React.PropTypes.string, // can be "Circle" , "Line" or "SemiCircle"
      elementCls: React.PropTypes.string,
      ctrCls: React.PropTypes.string,
      trailAccent: React.PropTypes.string, // check themeList.js for various accents of each theme
      animationDuration: React.PropTypes.number,
      setCompletionAccents: React.PropTypes.bool, // Completion Accents for percentage breakdowns 0%-30% / 30%-70% / 70%-100%
      setPercentageValue: React.PropTypes.bool,
      textValue:React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
          strokeWidth: 10,
          height: 50,
          width: 50,
          progressElementType: "Circle",
          trailAccent: "accent1",
          animationDuration: 1500,
          setCompletionAccents: false,
          elementCls: "",
          trailColor: "#eee",
          ctrCls: "",
          setPercentageValue: true,
            textValue:null
        };
    },

    getInitialState: function () {
        return{
            progressBar: null
        }
    },


    updateFeedbackProgressBar: function (containerId) {
        var themelist = new Skilltron.model.ThemeList();
        var currentTheme = themelist.getCurrentTheme();
        var element = document.querySelector(containerId);
        var accentColor = (this.props.setCompletionAccents) ? this.getCompletionColorAccent(this.props.value) : this.props.trailAccent;

        var config = {
            strokeWidth: this.props.strokeWidth,
            easing: 'easeInOut',
            duration: this.props.animationDuration,
            color: accentColor === "accent" ? themelist.getCurrentAccentColor() : currentTheme[accentColor],
            trailColor: this.props.trailColor,
            trailWidth: this.props.trailWidth
        },
        heightWidthConfig = {
            svgStyle: {
                height: (this.props.height + "px"),
                width: (this.props.width + "px")
            }
        };


        if(this.props.progressElementType === "Circle"){
          var constructor = ProgressBar.Circle;
          Object.assign(config , heightWidthConfig);
        }else if(this.props.progressElementType === "SemiCircle"){
          var constructor = ProgressBar.SemiCircle;
        }else if(this.props.progressElementType === "Line"){
          if(this.props.value >= 75 || this.props.value < 0){
              var leftSpacing = "50%",
              transform = 'translate(-50%, -50%)';
              var textColor = "#fff";
          }else if(this.props.value < 75){
              var leftSpacing = "{0}%".format(this.props.value);
              transform = 'translate(20%, -50%)';
              var textColor = config.color;
          }
          var lineTextConfig = {
              strokeWidth: this.props.strokeWidth,
              trailWidth: this.props.trailWidth,
              text: {
                  style: {
                      color: textColor,
                      position: 'absolute',
                      left: leftSpacing,
                      top: '50%',
                      padding: '0px',
                      margin: '0px',
                      transform: transform
                  },
              }
          };
          var constructor = ProgressBar.Line;
          Object.assign(config , lineTextConfig);
        }

        var bar = new constructor(element, config);

        var fraction = parseInt(element.getAttribute("data-value")) / 100;

        var canSetText = this.props.setPercentageValue;

        var textValue = this.props.textValue;
        this.setState({
            progressBar: bar
        });

        bar.animate(fraction, {
            duration: 250,
            step: function (state, circle) {
                if(textValue != null){
                    circle.setText(textValue);
                }
                else if(canSetText){
                    circle.setText(parseInt(element.getAttribute("data-value")) + "%");
                }
            }
        });
    },

    getCompletionColorAccent: function(value){
      if(value <= 30){
        var colorAccent = "themeNeutral3";
      }else if(value > 30 && value <= 70){
        var colorAccent = "themeNeutral2";
      }else{
        var colorAccent = "themeNeutral4";
      }
      return colorAccent;
    },

    componentDidMount: function () {
      this.updateFeedbackProgressBar("#progressElement-{0}".format(this.props.identifier));
    },

    componentWillUnmount: function () {
        if(this.state.progressBar){
            this.state.progressBar.destroy();
        }
    },

    render: function () {

      if(this.props.progressElementType === "Circle"){
        var elementCls = "progress-circle ";
      }else if(this.props.progressElementType === "SemiCircle"){
        var elementCls = "progress-bar ";
      }else if(this.props.progressElementType === "Line"){
        var elementCls = "progress-line ";
      };

      var dataValue = this.props.value < 0 ? 100 : this.props.value;

      var progressElement = (<div key={"progressElement-{0}".format(this.props.identifier)} className={this.props.ctrCls}>
                                <div id={"progressElement-{0}".format(this.props.identifier)}
                                     className={elementCls + this.props.elementCls}
                                     data-value={dataValue}/>
                              </div>);

      return (progressElement);
    }
});
