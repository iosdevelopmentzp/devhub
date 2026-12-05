import Foundation
import Testing
@testable import DevHubData

@Suite struct ClipboardThumbnailerTests {
    private typealias Images = ClipboardImageFixture

    @Test func aPNGIsKeptAsItIsAndGetsAThumbnailOf256OnTheLongSide() throws {
        let data = Images.png(width: 1_280, height: 720)

        let image = try #require(ClipboardThumbnailer.prepare(data))

        #expect(image.png == data)
        #expect(image.width == 1_280)
        #expect(image.height == 720)
        let thumbnail = try #require(Images.size(of: image.thumbnail))
        #expect(thumbnail.width == 256)
        #expect(thumbnail.height == 144)
        #expect(Images.type(of: image.thumbnail) == "public.png")
    }

    @Test func aTIFFBecomesAPNG() throws {
        let image = try #require(ClipboardThumbnailer.prepare(Images.tiff(width: 300, height: 600)))

        #expect(Images.type(of: image.png) == "public.png")
        #expect(Images.size(of: image.png)?.width == 300)
        #expect(Images.size(of: image.thumbnail)?.height == 256)
    }

    @Test func aSmallImageIsNotMadeLarger() throws {
        let image = try #require(ClipboardThumbnailer.prepare(Images.png(width: 40, height: 20)))

        #expect(Images.size(of: image.thumbnail)?.width == 40)
    }

    @Test func dataThatIsNoImageGivesNothing() {
        #expect(ClipboardThumbnailer.prepare(Data("not an image".utf8)) == nil)
    }
}
