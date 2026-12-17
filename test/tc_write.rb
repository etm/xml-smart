require File.expand_path(::File.dirname(__FILE__) + '/../lib/xml/smart')
require File.expand_path(::File.dirname(__FILE__) + '/smartrunner.rb')

class TestWrite < Minitest::Test
  def test_write
    tim = Time.now

    # When a closure is used, then the changes are written back to the disk
    XML::Smart.modify(::File.dirname(__FILE__) + "/EXAMPLE.xml") do |doc|
      node = doc.root.find("/test/names/name")[0]
      node.text = tim
    end
    
    # Print the document
    assert(XML::Smart.open(::File.dirname(__FILE__) + "/EXAMPLE.xml").find("string(/test/names/name)") == tim.to_s)
  end

  def test_write_failing_block
    # When the closure fails, then the file is not touched
    Tempfile.create(['EXAMPLE','.xml']) do |f|
      content = "<test>\n  <names/>\n  <more/>\n</test>\n"
      File.write(f.path,content)

      assert_output(/Undefined namespace prefix/) do
        assert_raises(XML::Smart::Error) do
          XML::Smart.modify(f.path) do |doc|
            doc.root.add("element")
            doc.find("//d:names")
          end
        end
      end
      assert_equal(content,File.read(f.path))

      # A successful change that shrinks the file leaves nothing behind
      XML::Smart.modify(f.path) do |doc|
        doc.find("/test/*").delete_all!
      end
      assert_equal("<test/>",File.read(f.path).strip)
    end
  end
end
