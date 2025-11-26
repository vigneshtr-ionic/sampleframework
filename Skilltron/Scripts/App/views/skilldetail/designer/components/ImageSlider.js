Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.");

SkilltronUI.view.skilldetail.ImageSlider = React.createClass({
    proptypes: {
        ctrCls: React.PropTypes.string,
        images: React.PropTypes.array.isRequired
    },

    getInitialState: function () {
      return {
          sliderClass : "",
          currentImage: 0
      }
    },

    componentWillUnmount: function () {
        clearInterval(this.state.interval);
    },

    render: function () {
       var toRender =  this.props.images.map(function (img,index) {
           return  <div className={"image {0}".format(this.state.currentImage === index ? "show-img" : "hide-img")}> <img className="btn-mobile" src={img.url} /> </div>
        },this);
        return (
            <div className={"img-slider-ctr {0} {1}".format(this.props.ctrCls,this.state.interval?"slide":"")} onMouseOver={this.startSlide} onMouseLeave={this.removeSlide}>
                {toRender}
            </div>
        );
    },

    startSlide: function () {
        var me = this;
        var currentImage = this.state.currentImage;
        if(!this.state.interval) {
            var interval = setInterval(function () {
                if (currentImage === me.props.images.length - 1) {
                    currentImage = 0;
                } else {
                    currentImage = currentImage + 1;
                }
                me.setState({
                    currentImage: currentImage
                })
            }, 1000);

            this.setState({
                interval: interval
            })
        }
    },

    removeSlide: function () {
        clearInterval(this.state.interval);
        this.setState({
            interval: null
        })
    }

});