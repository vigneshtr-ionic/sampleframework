Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardPage = (function () {

    var FlashcardPageClass = function (config) {
        config = config || {};
        this.pageId = config.pageId || new Date().valueOf();
        this.pageSequence = config.pageSequence || 0;
        this.pageMetaData = new Skilltron.model.flashcard.FlashcardPageMetaData(config.pageMetaData);
        this.pageItems = this.initItem(config.pageItems || []);
        this.isNew = config.isNew || false;
    };


    Utils.extend(FlashcardPageClass.prototype, {
        initItem:function(itemCollection){
            return itemCollection.map(function(item){
                return new Skilltron.model.flashcard.FlashcardPageItem(item);
            });
        },

        setPageMetaData: function(cfg){
            this.pageMetaData = new Skilltron.model.flashcard.FlashcardPageMetaData(cfg || {});
        },

        insertPageItem:function(itemType){
            var pageItem =  new Skilltron.model.flashcard.FlashcardPageItem({
                itemType:itemType,
                isNew:true,
                itemSequence: this.pageItems.length + 1
            });
            this.pageItems.push(pageItem);
            return pageItem;
        },

        deletePageItem:function(item){
            return this.pageItems.findAndRemove(function (pageItem) {
                return pageItem.pageItemId === item.pageItemId;
            });
        },

        hasAudioItem:function(){
            return this.getAudioItems().length > 0;
        },

        getAudioItems: function(){
            return this.pageItems.filter(function(item){
                return item.isAudio();
            })
        },

        isEmpty: function(){
            //if this is a quiz
            //then we need to handle the empty logic
            //differently
            if(this.isQuiz()){
                //group the items by the group name
                var groupItems = this.pageItems.reduce(function(previous, current) {
                    previous[current.itemContent.group] = (previous[current.itemContent.group] || []).concat(current);
                    return previous;
                }, {});
                return Object.values(groupItems)
                    .filter(function(items) {
                        return items.filter(function(item){
                            return !item.isEmpty();
                        }).length === 0;
                    }).length > 0;
            }

            return this.pageItems.filter(function(item){
                return !item.isEmpty();
            }).length === 0;
        },

        isQuiz: function(){
            return this.pageMetaData.isQuiz();
        },

        isUnanswered: function(ignoreNonMandatory){
            return this.pageMetaData.isQuiz() 
                && this.pageMetaData.questionResponse 
                && !this.pageMetaData.questionResponse.isAnswered()
                && (!ignoreNonMandatory || this.isMandatory());
        },

        isMandatory: function(){
            return this.pageMetaData.isMandatory();
        }
    });

    FlashcardPageClass.getFontColor = function (bgcolor,textColor) { ///Returns the more contrasting color
        function luminanace(r, g, b) {
            var a = [r, g, b].map(function (v) {
                v /= 255;
                return v <= 0.03928
                    ? v / 12.92
                    : Math.pow( (v + 0.055) / 1.055, 2.4 );
            });
            return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
        }

        function hexToRgb(hex) {
            var result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hex);
            return result ? [parseInt(result[1], 16),parseInt(result[2], 16),parseInt(result[3], 16)] : [0,0,0];
        }

        var rgbForBg = [0,0,0];
        var rgbForFont = [0,0,0];
        if(bgcolor.startsWith('#') || textColor.startsWith('#')) {
            rgbForBg = hexToRgb(bgcolor);
            rgbForFont = hexToRgb(textColor);
        } else {
            rgbForBg = bgcolor.match(/^rgb\((\d+),\s*(\d+),\s*(\d+)\)$/);
            rgbForFont = textColor.match(/^rgb\((\d+),\s*(\d+),\s*(\d+)\)$/);
        }
        if(rgbForBg && rgbForFont) {
            if ((luminanace(255, 255, 255) + 0.05) / (luminanace(rgbForFont[1], rgbForFont[2], rgbForFont[3]) + 0.05) > (luminanace(255, 255, 255) + 0.05) / (luminanace(rgbForBg[1], rgbForBg[2], rgbForBg[3]) + 0.05)) {
                return textColor;
            } else {
                return bgcolor;
            }
        } else {
            return textColor;
        }
    }


    return FlashcardPageClass;

})();

module.exports = Skilltron.model.flashcard.FlashcardPage;
